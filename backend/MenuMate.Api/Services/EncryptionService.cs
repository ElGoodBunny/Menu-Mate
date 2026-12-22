using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace MenuMate.Api.Services;

/// <summary>
/// Provides per-user encryption for sensitive profile data.
/// Uses AES-256-GCM with keys derived from user Firebase UID and a master key.
/// This ensures data is encrypted at rest but accessible across all devices where the user authenticates.
/// </summary>
public class EncryptionService
{
    private readonly byte[] _masterKey;

    public EncryptionService(IConfiguration configuration)
    {
        // Master key should be stored in Azure Key Vault in production
        var masterKeyString = configuration["EncryptionMasterKey"]
            ?? throw new InvalidOperationException("EncryptionMasterKey not configured");

        // Derive a 32-byte key from the master key string
        _masterKey = SHA256.HashData(Encoding.UTF8.GetBytes(masterKeyString));
    }

    /// <summary>
    /// Encrypts sensitive data using a user-specific key derived from their Firebase UID.
    /// </summary>
    /// <param name="plaintext">The data to encrypt</param>
    /// <param name="userId">Firebase UID of the user</param>
    /// <returns>Base64-encoded encrypted data with nonce and tag</returns>
    public string Encrypt(string plaintext, string userId)
    {
        if (string.IsNullOrEmpty(plaintext))
            return plaintext;

        var userKey = DeriveUserKey(userId);
        var nonce = new byte[AesGcm.NonceByteSizes.MaxSize]; // 12 bytes for GCM
        RandomNumberGenerator.Fill(nonce);

        var plaintextBytes = Encoding.UTF8.GetBytes(plaintext);
        var ciphertext = new byte[plaintextBytes.Length];
        var tag = new byte[AesGcm.TagByteSizes.MaxSize]; // 16 bytes

        using var aes = new AesGcm(userKey, AesGcm.TagByteSizes.MaxSize);
        aes.Encrypt(nonce, plaintextBytes, ciphertext, tag);

        // Combine nonce + tag + ciphertext for storage
        var combined = new byte[nonce.Length + tag.Length + ciphertext.Length];
        Buffer.BlockCopy(nonce, 0, combined, 0, nonce.Length);
        Buffer.BlockCopy(tag, 0, combined, nonce.Length, tag.Length);
        Buffer.BlockCopy(ciphertext, 0, combined, nonce.Length + tag.Length, ciphertext.Length);

        return Convert.ToBase64String(combined);
    }

    /// <summary>
    /// Decrypts data that was encrypted with the Encrypt method.
    /// </summary>
    /// <param name="encryptedData">Base64-encoded encrypted data</param>
    /// <param name="userId">Firebase UID of the user</param>
    /// <returns>Decrypted plaintext</returns>
    public string Decrypt(string encryptedData, string userId)
    {
        if (string.IsNullOrEmpty(encryptedData))
            return encryptedData;

        try
        {
            var userKey = DeriveUserKey(userId);
            var combined = Convert.FromBase64String(encryptedData);

            var nonceSize = AesGcm.NonceByteSizes.MaxSize;
            var tagSize = AesGcm.TagByteSizes.MaxSize;

            var nonce = new byte[nonceSize];
            var tag = new byte[tagSize];
            var ciphertext = new byte[combined.Length - nonceSize - tagSize];

            Buffer.BlockCopy(combined, 0, nonce, 0, nonceSize);
            Buffer.BlockCopy(combined, nonceSize, tag, 0, tagSize);
            Buffer.BlockCopy(combined, nonceSize + tagSize, ciphertext, 0, ciphertext.Length);

            var plaintext = new byte[ciphertext.Length];

            using var aes = new AesGcm(userKey, tagSize);
            aes.Decrypt(nonce, ciphertext, tag, plaintext);

            return Encoding.UTF8.GetString(plaintext);
        }
        catch (CryptographicException)
        {
            throw new UnauthorizedAccessException("Failed to decrypt data. Invalid user key or corrupted data.");
        }
    }

    /// <summary>
    /// Encrypts a list of strings as a JSON array.
    /// </summary>
    public string EncryptList(List<string> items, string userId)
    {
        if (items == null || items.Count == 0)
            return string.Empty;

        var json = JsonSerializer.Serialize(items);
        return Encrypt(json, userId);
    }

    /// <summary>
    /// Decrypts a JSON array back to a list of strings.
    /// </summary>
    public List<string> DecryptList(string encryptedData, string userId)
    {
        if (string.IsNullOrEmpty(encryptedData))
            return [];

        var json = Decrypt(encryptedData, userId);
        return JsonSerializer.Deserialize<List<string>>(json) ?? [];
    }

    /// <summary>
    /// Derives a unique 32-byte encryption key for a user by combining their Firebase UID with the master key.
    /// This ensures each user has a unique key, but it's reproducible across devices.
    /// </summary>
    private byte[] DeriveUserKey(string userId)
    {
        // Use HKDF (HMAC-based Key Derivation Function) for cryptographically secure key derivation
        var userIdBytes = Encoding.UTF8.GetBytes(userId);

        // Combine master key and user ID using HKDF
        using var hmac = new HMACSHA256(_masterKey);
        var derivedKey = hmac.ComputeHash(userIdBytes);

        return derivedKey; // 32 bytes for AES-256
    }
}
