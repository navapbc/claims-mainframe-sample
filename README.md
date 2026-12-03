# Claims batch system

**Purpose.** This is a sample system for practicing the PBIF (Public Benefit Innovation Fund) legacy modernization process. It stands in for a client's partly modernized mainframe system: a COBOL and JCL batch, plus a .NET web front end that was built on top of it. Everything in it is invented. It is not a real client system, and it holds no real data. Ticket: PBIFL-148.

A small batch claims system for mainframe-style processing. Claims are added, changed, deleted and reported on in a nightly batch job. All data lives in flat datasets. There are no database tables.

## What it does

Each day, transactions arrive in one dataset. The nightly job:

1. sorts them by claim number, then sequence number
2. edits them against the policy master and drops the bad ones into a reject dataset
3. applies the good ones (add, change, delete) to the claim master and writes a **new** master
4. sorts the new master by status and date to make a claim extract
5. prints a claims status report
6. sorts the rejects by reason code and prints a rejected transactions report
7. keeps a copy of the day's transactions and empties the daily dataset

The old claim master is never changed. If the update step fails, the job runs again from the start with the same old master.

## Layout

| Folder | Contents |
|---|---|
| `jcl/` | `DEFGDG` (one-time setup), `CLMDAILY` (the nightly job), `CLMRERUN` (finish the job after a late failure) |
| `cobol/` | `CLMEDIT`, `CLMUPDT`, `CLMRPT`, `CLMRJRPT` |
| `copybooks/` | record layouts and the reject reason codes |
| `data/` | sample input datasets (all invented) |
| `samples/` | the two reports as printed from the sample data |
| `gui/` | the web front end (ASP.NET Core, .NET 11) |
| `run/` | a script that runs the job on a workstation |
| `docs/` | record layouts, and the front end's screens with screenshots |

## The job, step by step

| Step | Program | Reads | Writes |
|---|---|---|---|
| STEP005 | IEFBR14 | | deletes last run's work and report datasets |
| STEP010 | SORT | `TRANS.DAILY` | `WORK.TRNSORT` |
| STEP020 | CLMEDIT | `WORK.TRNSORT`, `POLMAST` | `WORK.TRNOK`, `WORK.REJ1`, `WORK.CTLEDIT` |
| STEP030 | CLMUPDT | `CLMMAST(0)`, `WORK.TRNOK` | `CLMMAST(+1)`, `WORK.REJ2`, `WORK.CTLUPDT` |
| STEP040 | SORT | `CLMMAST(+1)` | `CLMEXTR` |
| STEP050 | CLMRPT | `CLMEXTR`, `WORK.CTLEDIT`, `WORK.CTLUPDT`, `CNTL(RUNDATE)` | `RPT.STATUS` |
| STEP060 | SORT | `WORK.REJ1` and `WORK.REJ2` (concatenated) | `WORK.REJSORT` |
| STEP070 | CLMRJRPT | `WORK.REJSORT`, `CNTL(RUNDATE)` | `RPT.REJECTS` |
| STEP080 | IEBGENER | `TRANS.DAILY` | `TRANS.HIST(+1)` |
| STEP090 | IEBGENER | nothing | empties `TRANS.DAILY` |

Dataset names start with `CLAIMS.PROD.`. A step runs only if every earlier step ended with return code 0.

The three sorts:

| Step | Sorted on | Positions |
|---|---|---|
| STEP010 | claim number, then sequence | 6,7 then 1,4 |
| STEP040 | status, claim date, claim number | 31,8 then 14,8 then 1,7 |
| STEP060 | reason code, then sequence | 28,2 then 1,4 |

## Edit and update rules

`CLMEDIT` gives each rejected transaction the first reason that applies:

| Code | Reason | Applies to |
|---|---|---|
| 01 | policy not found | add, change |
| 02 | amount not numeric | add, change |
| 03 | invalid action code | all |
| 04 | invalid claim date | add, change |
| 05 | claim already on file | add (found by `CLMUPDT`) |
| 06 | claim not on file | change, delete (found by `CLMUPDT`) |
| 07 | policy not active | add, change |
| 08 | amount over coverage limit | add, change |

The checks run in this order for an add or change: action, amount, date, policy, policy status, coverage limit. A delete is checked only for its action code.

`CLMUPDT` applies several transactions for one claim in sequence number order. A change replaces the policy, date and amount. It replaces the status only if the transaction has one. An add with no status gets `PENDING`.

## Restart

Work datasets are cataloged, so the job can restart at a step without STEP005.

- If STEP030 fails, its new master generation is deleted. Fix the cause and restart `CLMDAILY` at `STEP030`.
- If STEP030 finished and a later step failed, the new master already exists as generation `(0)`. Do not run STEP030 again. Run `CLMRERUN`, which is STEPs 040 to 090 reading the master as `(0)`.

## Run it on a workstation

The script in `run/` runs the same steps with GnuCOBOL and `sort`:

```sh
sh run/run_daily.sh
```

It rebuilds `build/` and `work/` from the files in `data/` each time, so two runs give the same output. The datasets appear in `work/` with names like the mainframe ones. The two reports in `samples/` are what it prints for the sample data.

What the sample data does:

- 14 transactions read, 8 accepted at edit, 6 rejected at edit
- the update adds 2 claims, changes 2, deletes 1 and rejects 3
- every reject reason from 01 to 08 appears at least once

## The front end

`gui/ClaimsWeb` is a web front end for the claims. It lists claims, shows one claim, adds a claim, shows what is waiting for the batch, shows the rejected transactions and shows the two reports. The screens are in [`docs/gui-screens.md`](docs/gui-screens.md).

It works on the batch system's datasets and nothing else. It reads the claim extract, the reject dataset and the reports. It adds a claim by appending a record to the daily transaction dataset, and the claim reaches the master only when the nightly batch runs.

Run it, from the repository root, after the batch has run once:

```sh
sh run/run_daily.sh
cd gui/ClaimsWeb
ASPNETCORE_ENVIRONMENT=Development dotnet run --urls http://localhost:5080
```

It looks for the datasets in `../../work`. Set `Mainframe:DatasetFolder` in `appsettings.json` to use another folder.

To process what the front end added, run the batch on the existing datasets:

```sh
RUN_DATE=20261204 sh run/run_daily.sh --continue
```

Without `--continue` the script starts over from `data/` and discards what the front end added.

### Known limits of the front end

- It adds claims only. Changes and deletes still go through the transaction file.
- It checks formats and lengths, not the policy master or the coverage limit, so the batch can reject a claim the form accepted.
- It keeps its own copy of the reject reason texts.
- It does not lock the transaction dataset. See `docs/gui-screens.md`.

## Differences from the mainframe

- The JCL has not been run on z/OS. The programs have been compiled and run with GnuCOBOL 3.2 only.
- On z/OS the datasets are `ORGANIZATION IS SEQUENTIAL` with fixed-length records. The programs here use `LINE SEQUENTIAL` so the datasets are readable text files. Records are the same 80 bytes.
- On z/OS the reports are `RECFM=FBA` with a carriage control byte that the compiler adds for `WRITE ... ADVANCING`. The files in `samples/` have no control byte.
- `sort` stands in for DFSORT. The sort fields in the JCL use DFSORT syntax.
- The policy master is read into a table at the start of `CLMEDIT` (up to 200 policies). A larger system would read it as a keyed file.
