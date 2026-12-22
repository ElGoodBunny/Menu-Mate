using FirebaseAdmin;
using Google.Apis.Auth.OAuth2;
using MenuMate.Api.Auth;
using MenuMate.Api.Data;
using MenuMate.Api.Services;
using Microsoft.AspNetCore.Authentication;
using Microsoft.EntityFrameworkCore;
using Microsoft.SemanticKernel;

var builder = WebApplication.CreateBuilder(args);

// ── Aspire Service Defaults ───────────────────────────────────────────────────
// Adds OpenTelemetry (traces, metrics, logs), health checks, service discovery.
builder.AddServiceDefaults();

// ── Firebase ──────────────────────────────────────────────────────────────────
// GOOGLE_APPLICATION_CREDENTIALS is injected by AppHost (path to service account JSON).
FirebaseApp.Create(new AppOptions
{
    Credential = GoogleCredential.GetApplicationDefault(),
});

builder.Services
    .AddAuthentication("Firebase")
    .AddScheme<AuthenticationSchemeOptions, FirebaseAuthHandler>("Firebase", null);

builder.Services.AddAuthorization();

// ── Semantic Kernel ───────────────────────────────────────────────────────────
// Use vLLM (OpenAI-compatible) when an endpoint is configured; fall back to OpenAI.
var vllmEndpoint = builder.Configuration["vLLM:Endpoint"];

if (!string.IsNullOrWhiteSpace(vllmEndpoint))
{
    builder.Services.AddKernel()
        .AddOpenAIChatCompletion(
            modelId: builder.Configuration["vLLM:Model"] ?? throw new InvalidOperationException("vLLM:Model is required when vLLM:Endpoint is set."),
            apiKey: builder.Configuration["vLLM:ApiKey"] ?? "EMPTY",
            endpoint: new Uri(vllmEndpoint));
}
else
{
    builder.Services.AddKernel()
        .AddOpenAIChatCompletion(
            modelId: builder.Configuration["OpenAI:Model"] ?? "gpt-4o-mini",
            apiKey: builder.Configuration["OpenAI:ApiKey"]!);
}

// ── Database ──────────────────────────────────────────────────────────────────
// Aspire-native registration: reads the connection string injected by AppHost,
// adds health checks, connection retry policies, and telemetry automatically.
builder.AddSqlServerDbContext<MenuMateDbContext>("MenuMateDb");

// ── App Services ──────────────────────────────────────────────────────────────
builder.Services.AddHttpContextAccessor();
builder.Services.AddHttpClient();
builder.Services.AddSingleton<EncryptionService>();
builder.Services.AddScoped<ILlmService, LlmService>();
builder.Services.AddScoped<IMenuAnalysisService, MenuAnalysisService>();
builder.Services.AddScoped<IChatService, ChatService>();
builder.Services.AddScoped<UserService>();
builder.Services.AddHttpClient<OsmService>();
builder.Services.AddScoped<IGooglePlacesService, GooglePlacesService>();
builder.Services.AddScoped<IWebScraperService, WebScraperService>();
builder.Services.AddScoped<IRestaurantMenuService, RestaurantMenuService>();

// ── Web ───────────────────────────────────────────────────────────────────────
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddOpenApi();

builder.Services.AddCors(o =>
    o.AddDefaultPolicy(p => p.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader()));

var app = builder.Build();

// ── Auto-migrate on startup ───────────────────────────────────────────────────
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<MenuMateDbContext>();
    db.Database.Migrate();
}

// ── Middleware pipeline ───────────────────────────────────────────────────────
if (app.Environment.IsDevelopment())
    app.MapOpenApi();

app.MapDefaultEndpoints(); // Aspire health check + liveness endpoints
app.UseCors();
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();

app.Run();
