# Record layouts

Every dataset has 80-byte fixed-length records (`RECFM=FB`, `LRECL=80`) except the two reports. Positions start at 1. The copybook that defines each layout is in `copybooks/`.

Amounts have 7 digits, then 2 decimals, with no decimal point and no sign. `000125000` is 1,250.00. Dates are `YYYYMMDD`.

## Transaction (`CLMTRN`)

| Positions | Field | Picture | Notes |
|---|---|---|---|
| 1-4 | sequence number | 9(4) | order within the day |
| 5 | action | X | A add, C change, D delete |
| 6-12 | claim number | X(7) | |
| 13-18 | policy number | X(6) | blank for a delete |
| 19-26 | claim date | X(8) | blank for a delete |
| 27-35 | amount | X(9) | digits, read as 9(7)V99 once checked |
| 36-43 | status | X(8) | blank keeps the current status on a change |
| 44-80 | filler | | |

## Claim master and claim extract (`CLMREC`)

The extract has the same layout as the master, in a different order.

| Positions | Field | Picture | Notes |
|---|---|---|---|
| 1-7 | claim number | X(7) | key, ascending in the master |
| 8-13 | policy number | X(6) | |
| 14-21 | claim date | X(8) | |
| 22-30 | amount | 9(7)V99 | |
| 31-38 | status | X(8) | PENDING, APPROVED or DENIED |
| 39-80 | filler | | |

## Policy master (`POLREC`)

| Positions | Field | Picture | Notes |
|---|---|---|---|
| 1-6 | policy number | X(6) | key, ascending |
| 7-26 | holder name | X(20) | |
| 27 | status | X | A active, I inactive |
| 28-36 | coverage limit | 9(7)V99 | |
| 37-80 | filler | | |

## Reject (`CLMREJ`)

| Positions | Field | Picture | Notes |
|---|---|---|---|
| 1-4 | sequence number | 9(4) | |
| 5 | action | X | as sent |
| 6-12 | claim number | X(7) | |
| 13-18 | policy number | X(6) | |
| 19-27 | amount | X(9) | as sent |
| 28-29 | reason code | X(2) | see `CLMERR` |
| 30-80 | filler | | |

## Control totals (`CLMCTL`)

One record per step, in `WORK.CTLEDIT` and `WORK.CTLUPDT`.

| Positions | Field | Picture |
|---|---|---|
| 1-8 | step name | X(8) |
| 9-13 | transactions read | 9(5) |
| 14-18 | accepted | 9(5) |
| 19-23 | rejected | 9(5) |
| 24-28 | claims added | 9(5) |
| 29-33 | claims changed | 9(5) |
| 34-38 | claims deleted | 9(5) |
| 39-80 | filler | |

`CLMEDIT` fills read, accepted and rejected. `CLMUPDT` fills read (the transactions it received), accepted, rejected, added, changed and deleted.

## Run date card

`CNTL(RUNDATE)` holds one record. Positions 1-8 are the run date as `YYYYMMDD`. Both reports print it in their headings.

## Reports

Both reports are 132 columns wide. On z/OS they are `RECFM=FBA`, `LRECL=133`.
