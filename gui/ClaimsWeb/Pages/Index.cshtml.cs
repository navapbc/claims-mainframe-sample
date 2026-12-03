using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages;

public class IndexModel(ClaimStore store) : PageModel
{
    public IReadOnlyList<Claim> Claims { get; private set; } = [];

    public decimal Total => Claims.Sum(claim => claim.Amount);

    public void OnGet()
    {
        Claims = store.GetClaims();
    }
}
