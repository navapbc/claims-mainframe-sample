using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages;

public class RejectedModel(ClaimStore store) : PageModel
{
    public IReadOnlyList<RejectedTransaction> Transactions { get; private set; } = [];

    public void OnGet()
    {
        Transactions = store.GetRejected();
    }
}
