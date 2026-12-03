using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Http.HttpResults;

namespace Ldi.Api;

/// <summary>Versioned, synthetic locations used for the portfolio demonstration.</summary>
public sealed record DemoCatalog(string Version, ProductResponse[] Products);

/// <summary>Product, comparable metrics, scenarios and visit checks.</summary>
public sealed record ProductResponse(
    string Id, string Name, string Description, MetricResponse[] Metrics, CandidateResponse[] Candidates,
    ScenarioResponse[] Scenarios, string[] VisitChecks);

/// <summary>An indicator, its unit and a traceable explanation of its value.</summary>
public sealed record MetricResponse(string Id, string Name, string Unit, string Evidence);

/// <summary>A synthetic location and its metrics. Null values preserve unavailable evidence.</summary>
public sealed record CandidateResponse(
    string Id, string Name, string Description, Dictionary<string, decimal?> Values);

/// <summary>A comparison scenario and its explicit vacancy assumption for investment.</summary>
public sealed record ScenarioResponse(string Id, string Name, decimal? VacancyRate);

/// <summary>Two or three location identifiers within the same product and scenario.</summary>
public sealed record CreateReportRequest(string[]? CandidateIds, string? Scenario);

/// <summary>An immutable comparison with the evidence version used for each indicator.</summary>
public sealed record ReportResponse(
    Guid Id, string Product, string EvidenceVersion, DateTimeOffset CreatedAt, ScenarioResponse Scenario,
    MetricResponse[] Metrics, CandidateResponse[] Candidates, string[] VisitChecks);

public interface IReportService
{
    ProductResponse? FindProduct(string product);
    ReportResponse? Compare(ProductResponse product, CreateReportRequest request, Guid session);
    Task<ReportResponse> SaveAsync(ReportResponse report, Guid session, CancellationToken cancellationToken);
    Task<ReportResponse?> ReadAsync(string product, Guid id, Guid session, CancellationToken cancellationToken);
}

public sealed class ReportService(DemoCatalog catalog, IReportStore store) : IReportService
{
    public ProductResponse? FindProduct(string product) => catalog.Products.FirstOrDefault(item => item.Id == product);

    public ReportResponse? Compare(ProductResponse product, CreateReportRequest request, Guid session)
    {
        if (request.CandidateIds is not { Length: >= 2 and <= 3 } ids ||
            ids.Distinct(StringComparer.Ordinal).Count() != ids.Length)
        {
            return null;
        }

        var scenario = product.Scenarios.FirstOrDefault(item => item.Id == request.Scenario);
        var candidates = product.Candidates
            .Where(candidate => ids.Contains(candidate.Id, StringComparer.Ordinal))
            .ToArray();
        if (scenario is null || candidates.Length != ids.Length)
        {
            return null;
        }

        if (scenario.VacancyRate is decimal vacancyRate)
        {
            candidates = candidates.Select(candidate =>
            {
                var values = new Dictionary<string, decimal?>(candidate.Values);
                var annualNet = GetValue(values, "mensualidad") * 12 * (1 - vacancyRate)
                    - GetValue(values, "gasto-anual");
                var price = GetValue(values, "precio");
                values["ingreso-neto"] = annualNet;
                values["rendimiento"] = price > 0 ? annualNet / price * 100 : null;
                return candidate with { Values = values };
            }).ToArray();
        }

        var selectedIds = string.Join(',', candidates.Select(candidate => candidate.Id));
        var identity = Encoding.UTF8.GetBytes($"{session:D}|{product.Id}|{catalog.Version}|{scenario.Id}|{selectedIds}");
        var reportId = new Guid(SHA256.HashData(identity).AsSpan(0, 16));
        return new ReportResponse(
            reportId, product.Id, catalog.Version, DateTimeOffset.UtcNow, scenario,
            product.Metrics, candidates, product.VisitChecks);
    }

    public Task<ReportResponse> SaveAsync(ReportResponse report, Guid session, CancellationToken cancellationToken) =>
        store.SaveAsync(report, session, cancellationToken);

    public Task<ReportResponse?> ReadAsync(
        string product, Guid id, Guid session, CancellationToken cancellationToken) =>
        store.ReadAsync(product, id, session, cancellationToken);

    private static decimal? GetValue(Dictionary<string, decimal?> values, string key) =>
        values.GetValueOrDefault(key);
}

public static class ReportEndpoints
{
    public static void MapReportEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/candidates", Results<Ok<ProductResponse>, NotFound> (
            string product, IReportService reports) =>
        {
            var result = reports.FindProduct(product);
            return result is null ? TypedResults.NotFound() : TypedResults.Ok(result);
        }).WithSummary("List comparable demonstration locations");

        group.MapPost("/reports", async Task<Results<Created<ReportResponse>, ValidationProblem, NotFound, UnauthorizedHttpResult>> (
            string product,
            CreateReportRequest request,
            HttpRequest http,
            IReportService reports,
            CancellationToken cancellationToken) =>
        {
            if (!TryReadSession(http, out var session))
            {
                return TypedResults.Unauthorized();
            }

            var selectedProduct = reports.FindProduct(product);
            if (selectedProduct is null)
            {
                return TypedResults.NotFound();
            }

            var comparison = reports.Compare(selectedProduct, request, session);
            if (comparison is null)
            {
                return TypedResults.ValidationProblem(new Dictionary<string, string[]>
                {
                    ["selection"] = ["Elige dos o tres ubicaciones distintas y un escenario del mismo producto."]
                });
            }

            var report = await reports.SaveAsync(comparison, session, cancellationToken);
            return TypedResults.Created($"/api/v1/{product}/reports/{report.Id:D}", report);
        }).WithSummary("Save a comparison with immutable metrics and evidence");

        group.MapGet("/reports/{id:guid}", async Task<Results<Ok<ReportResponse>, NotFound, UnauthorizedHttpResult>> (
            string product,
            Guid id,
            HttpRequest http,
            IReportService reports,
            CancellationToken cancellationToken) =>
        {
            if (!TryReadSession(http, out var session))
            {
                return TypedResults.Unauthorized();
            }

            var report = await reports.ReadAsync(product, id, session, cancellationToken);
            return report is null ? TypedResults.NotFound() : TypedResults.Ok(report);
        }).WithSummary("Reopen a report from the original product and session");
    }

    private static bool TryReadSession(HttpRequest http, out Guid session) =>
        Guid.TryParseExact(http.Headers["X-Ldi-Session"], "D", out session) && session != Guid.Empty;
}
