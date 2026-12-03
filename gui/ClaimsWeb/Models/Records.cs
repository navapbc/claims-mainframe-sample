namespace ClaimsWeb.Models;

public record Claim(string ClaimNo, string PolicyNo, string ClaimDate, decimal Amount, string Status);

public record PendingTransaction(
    string Sequence,
    string Action,
    string ClaimNo,
    string PolicyNo,
    string ClaimDate,
    string Amount);

public record RejectedTransaction(
    string Sequence,
    string Action,
    string ClaimNo,
    string PolicyNo,
    string Amount,
    string ReasonCode,
    string Reason);

public record BatchStamp(string? RunDate, DateTime? ExtractWritten);
