var builder = DistributedApplication.CreateBuilder(args);

// ── Secrets / Parameters ──────────────────────────────────────────────────────
// Values come from user secrets during dev (dotnet user-secrets set ...).
// In Azure (via azd), these map to Key Vault references automatically.
var openAiKey = builder.AddParameter("openai-api-key", secret: true);
var firebaseCredPath = builder.AddParameter("firebase-credentials-path");
var sqlPassword = builder.AddParameter("sql-password", secret: true);
var encryptionMasterKey = builder.AddParameter("encryption-master-key", secret: true);

// vLLM — OpenAI-compatible server.
// Set vllm-endpoint (e.g. "http://host:8000/v1") to use vLLM instead of OpenAI.
// Leave it empty to fall back to the standard OpenAI API.
// vllm-api-key: use "EMPTY" for unauthenticated local deployments.
var vllmEndpoint = builder.AddParameter("vllm-endpoint");
var vllmModel = builder.AddParameter("vllm-model");
var vllmApiKey = builder.AddParameter("vllm-api-key", secret: true);
var googlePlacesKey = builder.AddParameter("google-places-api-key", secret: true);

// ── SQL Server ────────────────────────────────────────────────────────────────
// Aspire spins up the SQL Server container for you — no docker-compose needed.
// Default user is 'sa'. Password is injected via parameter.
var sql = builder.AddSqlServer("sql", password: sqlPassword)
    .WithHostPort(50234)
    .WithDataVolume("menumate-sqldata")  // persists data across restarts
    .AddDatabase("MenuMateDb");

// ── API ───────────────────────────────────────────────────────────────────────
builder.AddProject<Projects.MenuMate_Api>("api")
    .WithEndpoint("http", e => e.Port = 5000)  // fixed port so Flutter config.dart always works
    .WithReference(sql)
    .WaitFor(sql)
    .WithEnvironment("OpenAI__ApiKey", openAiKey)
    .WithEnvironment("GOOGLE_APPLICATION_CREDENTIALS", firebaseCredPath)
    .WithEnvironment("vLLM__Endpoint", vllmEndpoint)
    .WithEnvironment("vLLM__Model", vllmModel)
    .WithEnvironment("GooglePlaces__ApiKey", googlePlacesKey)
    .WithEnvironment("vLLM__ApiKey", vllmApiKey)
    .WithEnvironment("EncryptionMasterKey", encryptionMasterKey);

builder.Build().Run();
