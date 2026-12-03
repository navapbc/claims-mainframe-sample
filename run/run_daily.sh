#!/bin/sh
# Runs the daily claims batch on a workstation with GnuCOBOL.
#
#   sh run/run_daily.sh              start over from the files in data/
#   sh run/run_daily.sh --continue   run on what is in work/ now
#   RUN_DATE=20261204 sh run/run_daily.sh --continue
#                                    the same, with a new run date
#
# Each step below matches a step in jcl/CLMDAILY.jcl. Datasets are
# plain files in work/, named like the mainframe datasets. A shell
# variable DD_<ddname> stands in for the DD statement. sort(1) stands
# in for DFSORT. A step that ends with a non-zero return code stops
# the run, as COND=(0,NE) does in the JCL.
#
# Without --continue the run rebuilds build/ and work/ from data/, so
# two runs give the same output. With --continue the transactions
# added since the last run are processed against the newest claim
# master, and the run writes the next master generation.

set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD="$ROOT/build"
WORK="$ROOT/work"
DSN="CLAIMS.PROD"
MODE="${1:-fresh}"

rm -rf "$BUILD"
mkdir -p "$BUILD"

if [ "$MODE" = "--continue" ]; then
    if [ ! -d "$WORK" ]; then
        echo "nothing to continue: run without --continue first" >&2
        exit 1
    fi
else
    rm -rf "$WORK"
    mkdir -p "$WORK"
fi

echo "== compile"
for PROGRAM in CLMEDIT CLMUPDT CLMRPT CLMRJRPT; do
    cobc -x -I "$ROOT/copybooks" -o "$BUILD/$PROGRAM" \
        "$ROOT/cobol/$PROGRAM.cbl"
done

if [ "$MODE" != "--continue" ]; then
    echo "== load the datasets (DEFGDG and the day's input)"
    cp "$ROOT/data/POLMAST.dat"           "$WORK/$DSN.POLMAST"
    cp "$ROOT/data/TRANS.DAILY.dat"       "$WORK/$DSN.TRANS.DAILY"
    cp "$ROOT/data/CLMMAST.G0001V00.dat"  "$WORK/$DSN.CLMMAST.G0001V00"
    cp "$ROOT/data/RUNDATE.dat"           "$WORK/$DSN.CNTL.RUNDATE"
fi

if [ -n "${RUN_DATE:-}" ]; then
    printf '%-80s\n' "$RUN_DATE" > "$WORK/$DSN.CNTL.RUNDATE"
fi

# CLAIMS.PROD.CLMMAST(0) is the newest generation and (+1) is the next.
OLDGEN=$(ls "$WORK" | grep "^$DSN.CLMMAST.G" | sort | tail -1)
OLDNUM=$(echo "$OLDGEN" | sed 's/.*\.G\([0-9][0-9][0-9][0-9]\)V00/\1/')
NEWNUM=$(expr "$OLDNUM" + 1)
NEWGEN=$(printf "$DSN.CLMMAST.G%04dV00" "$NEWNUM")
OLDMAST="$WORK/$OLDGEN"
NEWMAST="$WORK/$NEWGEN"

# The same for the history of daily transactions.
HISTGEN=$(ls "$WORK" | grep "^$DSN.TRANS.HIST.G" | sort | tail -1 || true)
if [ -z "$HISTGEN" ]; then
    HISTNUM=1
else
    HISTNUM=$(echo "$HISTGEN" | sed 's/.*\.G\([0-9][0-9][0-9][0-9]\)V00/\1/')
    HISTNUM=$(expr "$HISTNUM" + 1)
fi
NEWHIST=$(printf "$DSN.TRANS.HIST.G%04dV00" "$HISTNUM")

# Data files keep their full 80 bytes per record.
export COB_LS_FIXED=1

echo "== STEP010 sort the transactions by claim number, then sequence"
LC_ALL=C sort -s -t '|' -k1.6,1.12 -k1.1,1.4 \
    "$WORK/$DSN.TRANS.DAILY" > "$WORK/$DSN.WORK.TRNSORT"

echo "== STEP020 CLMEDIT"
export DD_POLMAST="$WORK/$DSN.POLMAST"
export DD_TRANIN="$WORK/$DSN.WORK.TRNSORT"
export DD_TRANOK="$WORK/$DSN.WORK.TRNOK"
export DD_REJECT1="$WORK/$DSN.WORK.REJ1"
export DD_CTLEDIT="$WORK/$DSN.WORK.CTLEDIT"
"$BUILD/CLMEDIT"

echo "== STEP030 CLMUPDT"
export DD_OLDMAST="$OLDMAST"
export DD_NEWMAST="$NEWMAST"
export DD_REJECT2="$WORK/$DSN.WORK.REJ2"
export DD_CTLUPDT="$WORK/$DSN.WORK.CTLUPDT"
"$BUILD/CLMUPDT"

echo "== STEP040 sort the new master by status, date, claim number"
LC_ALL=C sort -s -t '|' -k1.31,1.38 -k1.14,1.21 -k1.1,1.7 \
    "$NEWMAST" > "$WORK/$DSN.CLMEXTR"

# Reports are print files. Trailing blanks are trimmed.
unset COB_LS_FIXED

echo "== STEP050 CLMRPT"
export DD_RUNDATE="$WORK/$DSN.CNTL.RUNDATE"
export DD_CLMEXTR="$WORK/$DSN.CLMEXTR"
export DD_REPORT1="$WORK/$DSN.RPT.STATUS"
"$BUILD/CLMRPT"

echo "== STEP060 sort the rejects (both files) by reason, then sequence"
cat "$WORK/$DSN.WORK.REJ1" "$WORK/$DSN.WORK.REJ2" |
    LC_ALL=C sort -s -t '|' -k1.28,1.29 -k1.1,1.4 \
    > "$WORK/$DSN.WORK.REJSORT"

echo "== STEP070 CLMRJRPT"
export DD_REJSORT="$WORK/$DSN.WORK.REJSORT"
export DD_REPORT2="$WORK/$DSN.RPT.REJECTS"
"$BUILD/CLMRJRPT"

echo "== STEP080 keep a copy of the day's transactions"
cp "$WORK/$DSN.TRANS.DAILY" "$WORK/$NEWHIST"

echo "== STEP090 empty the daily transaction dataset"
: > "$WORK/$DSN.TRANS.DAILY"

echo "== done. old master $OLDGEN, new master $NEWGEN"
echo "== status report: work/$DSN.RPT.STATUS"
echo "== reject report: work/$DSN.RPT.REJECTS"
