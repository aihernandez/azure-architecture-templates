using System.Text.Json;
using Npgsql;
using NpgsqlTypes;

namespace Ldi.Api;

public interface IReportStore
{
    Task<bool> IsReadyAsync(CancellationToken cancellationToken);
    Task<ReportResponse> SaveAsync(ReportResponse report, Guid session, CancellationToken cancellationToken);
    Task<ReportResponse?> ReadAsync(string product, Guid id, Guid session, CancellationToken cancellationToken);
}

internal sealed record SavedReport(Guid Session, ReportResponse Report);

internal sealed class FileReportStore(string directory) : IReportStore
{
    public Task<bool> IsReadyAsync(CancellationToken cancellationToken)
    {
        Directory.CreateDirectory(directory);
        return Task.FromResult(true);
    }

    public async Task<ReportResponse> SaveAsync(
        ReportResponse report, Guid session, CancellationToken cancellationToken)
    {
        Directory.CreateDirectory(directory);
        var path = Path.Combine(directory, $"{report.Id:N}.json");
        var staging = Path.Combine(directory, $"{Guid.NewGuid():N}.tmp");
        try
        {
            await using (var file = File.Open(staging, FileMode.CreateNew))
            {
                await JsonSerializer.SerializeAsync(
                    file, new SavedReport(session, report), JsonSerializerOptions.Web, cancellationToken);
            }

            File.Move(staging, path);
            return report;
        }
        catch (IOException) when (File.Exists(path))
        {
            return await ReadAsync(report.Product, report.Id, session, cancellationToken)
                ?? throw new InvalidOperationException("The saved report did not match its owner.");
        }
        finally
        {
            File.Delete(staging);
        }
    }

    public async Task<ReportResponse?> ReadAsync(
        string product, Guid id, Guid session, CancellationToken cancellationToken)
    {
        var path = Path.Combine(directory, $"{id:N}.json");
        if (!File.Exists(path))
        {
            return null;
        }

        await using var file = File.OpenRead(path);
        var saved = await JsonSerializer.DeserializeAsync<SavedReport>(file, JsonSerializerOptions.Web, cancellationToken);
        return saved?.Session == session && saved.Report.Product == product ? saved.Report : null;
    }
}

internal sealed class PostgresReportStore(NpgsqlDataSource database) : IReportStore
{
    public async Task<bool> IsReadyAsync(CancellationToken cancellationToken)
    {
        try
        {
            await using var command = database.CreateCommand("SELECT id FROM portfolio_reports WHERE false");
            command.CommandTimeout = 5;
            await command.ExecuteScalarAsync(cancellationToken);
            return true;
        }
        catch (NpgsqlException)
        {
            return false;
        }
    }

    public async Task<ReportResponse> SaveAsync(
        ReportResponse report, Guid session, CancellationToken cancellationToken)
    {
        await using var command = database.CreateCommand("""
            INSERT INTO portfolio_reports (id, product, session_id, payload)
            VALUES ($1, $2, $3, $4)
            ON CONFLICT (id) DO NOTHING
            """);
        command.Parameters.Add(new NpgsqlParameter<Guid> { TypedValue = report.Id });
        command.Parameters.Add(new NpgsqlParameter<string> { TypedValue = report.Product });
        command.Parameters.Add(new NpgsqlParameter<Guid> { TypedValue = session });
        command.Parameters.Add(new NpgsqlParameter<string>
        {
            NpgsqlDbType = NpgsqlDbType.Jsonb,
            TypedValue = JsonSerializer.Serialize(report, JsonSerializerOptions.Web)
        });
        if (await command.ExecuteNonQueryAsync(cancellationToken) == 1)
        {
            return report;
        }

        return await ReadAsync(report.Product, report.Id, session, cancellationToken)
            ?? throw new InvalidOperationException("The saved report did not match its owner.");
    }

    public async Task<ReportResponse?> ReadAsync(
        string product, Guid id, Guid session, CancellationToken cancellationToken)
    {
        await using var command = database.CreateCommand("""
            SELECT payload FROM portfolio_reports
            WHERE id = $1 AND product = $2 AND session_id = $3
            """);
        command.Parameters.Add(new NpgsqlParameter<Guid> { TypedValue = id });
        command.Parameters.Add(new NpgsqlParameter<string> { TypedValue = product });
        command.Parameters.Add(new NpgsqlParameter<Guid> { TypedValue = session });
        var payload = await command.ExecuteScalarAsync(cancellationToken);
        return payload is string json ? JsonSerializer.Deserialize<ReportResponse>(json, JsonSerializerOptions.Web) : null;
    }
}
