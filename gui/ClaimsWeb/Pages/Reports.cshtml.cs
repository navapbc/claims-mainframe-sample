using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages;

public class ReportsModel(ClaimStore store) : PageModel
{
    public string? StatusReport { get; private set; }

    public string? RejectReport { get; private set; }

    public void OnGet()
    {
        StatusReport = store.ReadReport("RPT.STATUS");
        RejectReport = store.ReadReport("RPT.REJECTS");
    }
}
