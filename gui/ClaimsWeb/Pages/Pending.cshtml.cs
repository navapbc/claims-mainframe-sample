using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages;

public class PendingModel(ClaimStore store) : PageModel
{
    public IReadOnlyList<PendingTransaction> Transactions { get; private set; } = [];

    public void OnGet()
    {
        Transactions = store.GetPending();
    }
}
