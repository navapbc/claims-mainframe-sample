using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClaimsWeb.Pages.Claims;

public class AddModel(ClaimStore store) : PageModel
{
    [BindProperty]
    public ClaimInput Input { get; set; } = new();

    public void OnGet()
    {
    }

    public IActionResult OnPost()
    {
        if (Input.Amount is { } amount && amount != decimal.Round(amount, 2))
        {
            ModelState.AddModelError("Input.Amount", "Use at most 2 decimal places.");
        }

        if (!ModelState.IsValid)
        {
            return Page();
        }

        var claimNo = Input.ClaimNo!.Trim().ToUpperInvariant();
        var sequence = store.AddClaim(
            claimNo,
            Input.PolicyNo!.Trim().ToUpperInvariant(),
            Input.ClaimDate!.Value,
            Input.Amount!.Value);

        TempData["Message"] =
            $"Claim {claimNo} was sent to the batch as transaction {sequence}. It will be processed at the next run.";
        return RedirectToPage("/Pending");
    }

    public class ClaimInput
    {
        [Required(ErrorMessage = "Enter the claim number.")]
        [StringLength(7, MinimumLength = 7, ErrorMessage = "The claim number is 7 characters.")]
        public string? ClaimNo { get; set; }

        [Required(ErrorMessage = "Enter the policy number.")]
        [StringLength(6, MinimumLength = 6, ErrorMessage = "The policy number is 6 characters.")]
        public string? PolicyNo { get; set; }

        [Required(ErrorMessage = "Enter the claim date.")]
        public DateOnly? ClaimDate { get; set; }

        [Required(ErrorMessage = "Enter the amount.")]
        [Range(typeof(decimal), "0.01", "9999999.99", ErrorMessage = "The amount must be between 0.01 and 9,999,999.99.")]
        public decimal? Amount { get; set; }
    }
}
