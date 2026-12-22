# Encryption Setup Guide

## Overview

MenuMate now encrypts sensitive user profile data (allergies, preferences, goals, religion) at rest in the database. This implementation uses **AES-256-GCM** encryption with per-user encryption keys.

## How It Works

### Architecture

1. **Per-User Encryption Keys**: Each user has a unique encryption key derived from their Firebase UID combined with a master key
2. **Key Derivation**: Uses HMAC-SHA256 to derive user-specific keys from the Firebase UID and master key
3. **Encryption Algorithm**: AES-256-GCM (Galois/Counter Mode) provides both confidentiality and authenticity
4. **Cross-Device Access**: Since keys are derived from the Firebase UID, data can be decrypted on any device where the user authenticates

### Security Benefits

- **Data at Rest Protection**: Sensitive data is encrypted in the database
- **Per-User Isolation**: Each user's data is encrypted with a unique key
- **Reproductibility**: Keys are deterministically derived, allowing access from any authenticated device
- **Authentication Bound**: Encryption keys are bound to Firebase authentication
- **No Key Storage**: User keys are never stored; they're derived on-demand from the Firebase UID

## Setup Instructions

### Development Environment

1. **Generate a Secure Master Key**

   ```powershell
   # Generate a cryptographically secure random string (64 characters)
   [Convert]::ToBase64String((1..48 | ForEach-Object { Get-Random -Maximum 256 }))
   ```

2. **Set the Master Key as a User Secret**

   ```powershell
   cd backend/MenuMate.AppHost
   dotnet user-secrets set "encryption-master-key" "YOUR_GENERATED_KEY_HERE"
   ```

3. **Apply Database Migration**

   ```powershell
   cd backend/MenuMate.Api
   dotnet ef database update
   ```

   **⚠️ WARNING**: This migration will drop existing profile columns. Existing profile data will be lost. If you have production data, you must create a data migration script to re-encrypt existing data.

### Production Deployment (Azure)

1. **Store Master Key in Azure Key Vault**

   ```bash
   az keyvault secret set --vault-name <your-keyvault> --name "encryption-master-key" --value "<your-generated-key>"
   ```

2. **.NET Aspire automatically retrieves secrets from Key Vault** when deployed via `azd up`

3. **Key Rotation** (if needed in the future):
   - Generate a new master key
   - Implement a migration that decrypts with the old key and re-encrypts with the new key
   - Update the Key Vault secret

## Data Migration from Existing Profiles

If you have existing user profiles that need to be migrated to the encrypted format:

1. **Before applying the migration**, create a backup:

   ```sql
   SELECT * INTO Profiles_Backup FROM Profiles;
   ```

2. **Create a migration script** (example):

   ```csharp
   // In Up() method after adding new columns but before dropping old ones:
   // Read old data, encrypt it with EncryptionService, write to new columns
   ```

3. **Or manually re-create profiles**: Users will need to re-enter their profile information on next login

## Technical Details

### EncryptionService API

```csharp
// Encrypt a single string
string encrypted = encryptionService.Encrypt("sensitive data", userId);

// Decrypt a string
string decrypted = encryptionService.Decrypt(encrypted, userId);

// Encrypt a list (serializes to JSON first)
string encryptedList = encryptionService.EncryptList(new List<string> { "item1", "item2" }, userId);

// Decrypt back to list
List<string> decryptedList = encryptionService.DecryptList(encryptedList, userId);
```

### Encrypted Data Format

Encrypted data is stored as Base64-encoded strings containing:

- **Nonce** (12 bytes): Random value for GCM mode
- **Authentication Tag** (16 bytes): Ensures data integrity
- **Ciphertext** (variable): The encrypted payload

Total storage overhead: ~28 bytes + base64 encoding overhead (~33% size increase)

### Database Schema

```sql
CREATE TABLE Profiles (
    UserId NVARCHAR(450) PRIMARY KEY,
    AllergienEncrypted NVARCHAR(4000),      -- Encrypted JSON array
    PraeferenzenEncrypted NVARCHAR(4000),   -- Encrypted JSON array
    ZieleEncrypted NVARCHAR(4000),          -- Encrypted JSON array
    ReligionEncrypted NVARCHAR(1000),       -- Encrypted string
    UpdatedAt DATETIME2
);
```

## Security Considerations

### ✅ Protections Provided

- Encrypted data at rest in the database
- Protection against database breaches (data is unreadable without the master key)
- Per-user key isolation (one user's data can't be decrypted with another user's key)
- Authentication-bound encryption (must have valid Firebase credentials)

### ⚠️ Limitations

- **Not end-to-end encrypted**: The backend can decrypt data (necessary for AI processing)
- **Master key compromise**: If the master key is compromised, all data can be decrypted
- **Key rotation complexity**: Changing the master key requires re-encrypting all data
- **No forward secrecy**: Past data can be decrypted if the master key is later compromised

### 🔒 Best Practices

1. **Protect the Master Key**:
   - Never commit it to source control
   - Use Azure Key Vault in production
   - Restrict access to admins only
   - Rotate periodically (with proper data migration)

2. **Audit Access**:
   - Log all profile decryption operations
   - Monitor for unusual access patterns
   - Enable Azure Monitor alerts

3. **Compliance**:
   - This encryption helps meet GDPR requirements for "appropriate technical measures"
   - Document encryption in privacy policy
   - Maintain key management procedures

## Troubleshooting

### "EncryptionMasterKey not configured"

- Ensure the user secret is set in `MenuMate.AppHost`
- Check that the parameter is correctly passed to the API environment

### "Failed to decrypt data"

- User data may have been encrypted with a different master key
- Data corruption in the database
- Check that the correct Firebase UID is being used

### Migration Errors

- Ensure backup is taken before applying migrations
- Check SQL Server permissions
- Verify no foreign key constraints are blocking the migration

## Future Enhancements

Potential improvements for even stronger security:

1. **Client-Side Encryption**: Encrypt on the mobile device before sending to backend
2. **Key Rotation Support**: Automated migration tools for rotating the master key
3. **Multiple Key Versions**: Support decrypting with old keys during transition periods
4. **Hardware Security Modules (HSM)**: Use Azure Managed HSM for key management
5. **Audit Logging**: Comprehensive logging of all encryption/decryption operations
