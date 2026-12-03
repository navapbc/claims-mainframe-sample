using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages.Claims;

public class DetailModel(ClaimStore store) : PageModel
{
    public Claim? Claim { get; private set; }

    public IReadOnlyList<PendingTransaction> Waiting { get; private set; } = [];

    public IActionResult OnGet(string id)
    {
        Claim = store.FindClaim(id);
        if (Claim is null)
        {
            return NotFound();
        }

        Waiting = store.GetPending().Where(transaction => transaction.ClaimNo == id).ToList();
        return Page();
    }
}
