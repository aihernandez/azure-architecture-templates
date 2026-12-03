using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Ldi.Api;
using Microsoft.AspNetCore.Http.HttpResults;
using Npgsql;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddOpenApi();
builder.Services.AddProblemDetails();
builder.Services.ConfigureHttpJsonOptions(options =>
{
    options.SerializerOptions.PropertyNameCaseInsensitive = false;
    options.SerializerOptions.AllowDuplicateProperties = false;
});

var configuredKey = builder.Configuration["LDI_BFF_KEY"];
if (string.IsNullOrWhiteSpace(configuredKey) || configuredKey.Length < 32)
{
    throw new InvalidOperationException("Provide an LDI_BFF_KEY of at least 32 characters.");
}

var expectedKey = Encoding.UTF8.GetBytes(configuredKey);
var catalogPath = Path.Combine(builder.Environment.ContentRootPath, "catalog.json");
var catalog = JsonSerializer.Deserialize<DemoCatalog>(
    await File.ReadAllTextAsync(catalogPath), JsonSerializerOptions.Web)
    ?? throw new InvalidOperationException("The demonstration catalog is missing.");
builder.Services.AddSingleton(catalog);
builder.Services.AddSingleton<IReportService, ReportService>();

var postgres = builder.Configuration.GetConnectionString("Portfolio");
if (!string.IsNullOrWhiteSpace(postgres))
{
    builder.Services.AddSingleton(_ => NpgsqlDataSource.Create(postgres));
    builder.Services.AddSingleton<IReportStore, PostgresReportStore>();
}
else
{
    var directory = builder.Configuration["LDI_REPORT_DIR"]
        ?? Path.Combine(builder.Environment.ContentRootPath, ".reports");
    builder.Services.AddSingleton<IReportStore>(new FileReportStore(directory));
}

var app = builder.Build();
app.UseExceptionHandler();
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.MapGet("/healthz", () => TypedResults.Ok()).WithSummary("Process health");
app.MapGet("/readyz", async Task<Results<Ok, StatusCodeHttpResult>> (
    IReportStore reports,
    CancellationToken cancellationToken) =>
{
    return await reports.IsReadyAsync(cancellationToken)
        ? TypedResults.Ok()
        : TypedResults.StatusCode(StatusCodes.Status503ServiceUnavailable);
}).WithSummary("Report storage is available");

var api = app.MapGroup("/api/v1/{product}")
    .AddEndpointFilter(async (context, next) =>
    {
        var headers = context.HttpContext.Request.Headers;
        if (!headers.TryGetValue("X-Ldi-Bff-Key", out var key) || key.Count != 1 ||
            !CryptographicOperations.FixedTimeEquals(expectedKey, Encoding.UTF8.GetBytes(key.ToString())))
        {
            return TypedResults.Unauthorized();
        }

        context.HttpContext.Response.Headers.CacheControl = "no-store";
        return await next(context);
    });
api.MapReportEndpoints();

app.Run();
