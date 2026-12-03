# Claims front end: screens

The front end is a web application in `gui/ClaimsWeb` (ASP.NET Core Razor Pages, .NET 11). It replaces the old way of getting claims in and reading results out. It does not run any of the batch programs and it has no database. It reads and writes the batch system's datasets in a shared folder, which is the landing area for the file transfer to and from the mainframe.

Every screen carries a banner with the run date and the time the claim extract was written, so a user can tell how old the data is.

| Screen | Reads | Writes |
|---|---|---|
| Claims | `CLMEXTR` (claim extract) | |
| Claim detail | `CLMEXTR`, `TRANS.DAILY` | |
| Add a claim | `TRANS.DAILY` (to pick the next sequence number) | `TRANS.DAILY` (appends one record) |
| Waiting for the batch | `TRANS.DAILY` | |
| Rejected | `WORK.REJSORT` | |
| Reports | `RPT.STATUS`, `RPT.REJECTS` | |

The front end never writes the claim master. Claims change only when the nightly batch runs.

## Claims

The claims on file after the last batch run, in the order of the claim extract (status, then date).

![Claims list](screens/01-claim-list.png)

## Claim detail

One claim. If a transaction for the claim is waiting for the next run, the screen says so.

![Claim detail](screens/02-claim-detail.png)

## Add a claim

The form checks that each field is present and has the right length or format. It does not check the policy. The claim is written to the day's transaction file and the user is sent to the waiting list.

![Add a claim](screens/05-add-claim.png)

The form's own checks:

![Add a claim with errors](screens/06-add-claim-errors.png)

## Waiting for the batch

The transactions in the daily transaction file. They stay here until the next batch run. After a run the file is empty.

![Waiting for the batch](screens/07-waiting-for-the-batch.png)

## After the next batch run

The batch added C000120. It rejected C000121 because policy P10099 is not on the policy master, a check the form does not make.

![Claims after the run](screens/08-claim-list-after-run.png)

![Rejected after the run](screens/09-rejected-after-run.png)

## Rejected

The rejects from the run shown in the first screenshots, before the new transactions were added: every reason code the batch can give.

![Rejected transactions](screens/03-rejected.png)

## Reports

The two reports the batch prints, shown as plain text.

![Reports](screens/04-reports.png)

## What the front end does not do

- It adds claims only. Changing or deleting a claim is still done by sending a transaction file to the batch.
- It does not check a policy against the policy master, or the amount against the coverage limit.
- It keeps its own table of reject reason texts, copied from the batch's `CLMERR` copybook.
- It takes the next sequence number from the transaction file and does not lock the file. Two users adding at the same moment can get the same number. A claim added between the batch's copy of the transaction file (STEP080) and its emptying (STEP090) is lost.
- It has no sign-in.
