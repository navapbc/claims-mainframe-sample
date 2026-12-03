using System.Globalization;
using ClaimsWeb.Models;

namespace ClaimsWeb.Services;

// Reads and writes the batch system's fixed-width datasets. Every record is 80 bytes. Amounts have
// 7 digits and 2 decimals with no decimal point, so 000125000 is 1,250.00.
public class ClaimStore(DatasetStore datasets)
{
    // The reason codes the batch can give a rejected transaction.
    private static readonly Dictionary<string, string> ReasonText = new()
    {
        ["01"] = "Policy not found",
        ["02"] = "Amount not numeric",
        ["03"] = "Invalid action code",
        ["04"] = "Invalid claim date",
        ["05"] = "Claim already on file",
        ["06"] = "Claim not on file",
        ["07"] = "Policy not active",
        ["08"] = "Amount over coverage limit",
    };

    private static readonly Dictionary<string, string> ActionText = new()
    {
        ["A"] = "Add",
        ["C"] = "Change",
        ["D"] = "Delete",
    };

    public IReadOnlyList<Claim> GetClaims() =>
        datasets.ReadRecords("CLMEXTR").Select(ParseClaim).ToList();

    public Claim? FindClaim(string claimNo) =>
        GetClaims().FirstOrDefault(claim => claim.ClaimNo == claimNo);

    public IReadOnlyList<PendingTransaction> GetPending() =>
        datasets.ReadRecords("TRANS.DAILY").Select(ParsePending).ToList();

    public IReadOnlyList<RejectedTransaction> GetRejected() =>
        datasets.ReadRecords("WORK.REJSORT").Select(ParseRejected).ToList();

    public string? ReadReport(string dataset) =>
        datasets.Exists(dataset) ? File.ReadAllText(datasets.PathOf(dataset)) : null;

    public BatchStamp GetBatchStamp()
    {
        var runDate = datasets.ReadRecords("CNTL.RUNDATE").FirstOrDefault()?.Trim();
        var extract = datasets.PathOf("CLMEXTR");
        DateTime? written = File.Exists(extract) ? File.GetLastWriteTime(extract) : null;
        return new BatchStamp(FormatDate(runDate), written);
    }

    // The batch picks this record up at its next run. The claim is not on the master until then.
    public string AddClaim(string claimNo, string policyNo, DateOnly claimDate, decimal amount)
    {
        var sequence = NextSequence();
        var cents = (long)Math.Round(amount * 100m);
        var record = FormattableString
            .Invariant($"{sequence:D4}A{claimNo,-7}{policyNo,-6}{claimDate:yyyyMMdd}{cents:D9}")
            .PadRight(80);

        var path = datasets.PathOf("TRANS.DAILY");
        var prefix = EndsMidLine(path) ? "\n" : "";
        File.AppendAllText(path, prefix + record + "\n");
        return sequence.ToString("D4", CultureInfo.InvariantCulture);
    }

    private int NextSequence() =>
        GetPending()
            .Select(transaction => int.TryParse(transaction.Sequence, out var number) ? number : 0)
            .DefaultIfEmpty(0)
            .Max() + 1;

    private static bool EndsMidLine(string path)
    {
        if (!File.Exists(path) || new FileInfo(path).Length == 0)
        {
            return false;
        }

        using var stream = File.OpenRead(path);
        stream.Seek(-1, SeekOrigin.End);
        return stream.ReadByte() != '\n';
    }

    private static Claim ParseClaim(string line)
    {
        var record = line.PadRight(80);
        return new Claim(
            record[..7].Trim(),
            record.Substring(7, 6).Trim(),
            FormatDate(record.Substring(13, 8)) ?? record.Substring(13, 8).Trim(),
            long.TryParse(record.Substring(21, 9), out var cents) ? cents / 100m : 0m,
            record.Substring(30, 8).Trim());
    }

    private static PendingTransaction ParsePending(string line)
    {
        var record = line.PadRight(80);
        return new PendingTransaction(
            record[..4],
            ActionName(record.Substring(4, 1)),
            record.Substring(5, 7).Trim(),
            record.Substring(12, 6).Trim(),
            FormatDate(record.Substring(18, 8)) ?? record.Substring(18, 8).Trim(),
            FormatAmount(record.Substring(26, 9)));
    }

    private static RejectedTransaction ParseRejected(string line)
    {
        var record = line.PadRight(80);
        var code = record.Substring(27, 2);
        return new RejectedTransaction(
            record[..4],
            ActionName(record.Substring(4, 1)),
            record.Substring(5, 7).Trim(),
            record.Substring(12, 6).Trim(),
            FormatAmount(record.Substring(18, 9)),
            code,
            ReasonText.GetValueOrDefault(code, "Unknown reason"));
    }

    private static string ActionName(string code) => ActionText.GetValueOrDefault(code, code);

    private static string FormatAmount(string raw) =>
        long.TryParse(raw, out var cents)
            ? (cents / 100m).ToString("N2", CultureInfo.InvariantCulture)
            : raw.Trim();

    private static string? FormatDate(string? yyyymmdd) =>
        DateTime.TryParseExact(
            yyyymmdd?.Trim(),
            "yyyyMMdd",
            CultureInfo.InvariantCulture,
            DateTimeStyles.None,
            out var date)
            ? date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
            : null;
}
