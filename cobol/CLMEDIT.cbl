       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLMEDIT.
      *****************************************************************
      * CLMEDIT - EDIT THE DAILY CLAIM TRANSACTIONS
      *
      * READS THE SORTED TRANSACTIONS AND THE POLICY MASTER. A
      * TRANSACTION THAT PASSES EVERY CHECK GOES TO THE ACCEPTED FILE
      * FOR CLMUPDT. ONE THAT FAILS GOES TO THE REJECT FILE WITH THE
      * FIRST REASON CODE THAT APPLIED (SEE CLMERR).
      *
      * CHECKS, IN ORDER
      *   ACTION IS A, C OR D
      *   ADD AND CHANGE ONLY: AMOUNT IS NUMERIC, DATE IS A REAL
      *   CALENDAR DATE, POLICY IS ON THE POLICY MASTER AND ACTIVE,
      *   AMOUNT IS WITHIN THE POLICY COVERAGE LIMIT
      *
      * DD NAMES  POLMAST  POLICY MASTER, INPUT
      *           TRANIN   SORTED TRANSACTIONS, INPUT
      *           TRANOK   ACCEPTED TRANSACTIONS, OUTPUT
      *           REJECT1  REJECTED TRANSACTIONS, OUTPUT
      *           CTLEDIT  CONTROL TOTALS, OUTPUT
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POLICY-FILE ASSIGN TO POLMAST
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-POL-STATUS.
           SELECT TRAN-FILE ASSIGN TO TRANIN
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-TRN-STATUS.
           SELECT ACCEPT-FILE ASSIGN TO TRANOK
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-ACC-STATUS.
           SELECT REJECT-FILE ASSIGN TO REJECT1
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-REJ-STATUS.
           SELECT CONTROL-FILE ASSIGN TO CTLEDIT
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-CTL-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  POLICY-FILE.
           COPY POLREC.
       FD  TRAN-FILE.
           COPY CLMTRN.
       FD  ACCEPT-FILE.
       01  ACCEPT-OUT-REC          PIC X(80).
       FD  REJECT-FILE.
       01  REJECT-OUT-REC          PIC X(80).
       FD  CONTROL-FILE.
           COPY CLMCTL.

       WORKING-STORAGE SECTION.
           COPY CLMERR.
           COPY CLMREJ.
       01  WS-FILE-STATUSES.
           05  WS-POL-STATUS       PIC X(02).
           05  WS-TRN-STATUS       PIC X(02).
           05  WS-ACC-STATUS       PIC X(02).
           05  WS-REJ-STATUS       PIC X(02).
           05  WS-CTL-STATUS       PIC X(02).
       01  WS-SWITCHES.
           05  WS-TRAN-EOF-SW      PIC X(01) VALUE 'N'.
               88  TRAN-EOF        VALUE 'Y'.
           05  WS-POL-EOF-SW       PIC X(01) VALUE 'N'.
               88  POL-EOF         VALUE 'Y'.
           05  WS-VALID-SW         PIC X(01) VALUE 'Y'.
               88  TRAN-VALID      VALUE 'Y'.
               88  TRAN-INVALID    VALUE 'N'.
           05  WS-FOUND-SW         PIC X(01) VALUE 'N'.
               88  POLICY-FOUND    VALUE 'Y'.
               88  POLICY-NOT-FOUND VALUE 'N'.
       01  WS-REASON               PIC X(02).
       01  WS-COUNTS.
           05  WS-READ-CT          PIC 9(05) VALUE 0.
           05  WS-ACCEPT-CT        PIC 9(05) VALUE 0.
           05  WS-REJECT-CT        PIC 9(05) VALUE 0.
       01  WS-SUBSCRIPTS.
           05  WS-SUB              PIC 9(04).
           05  WS-FOUND-SUB        PIC 9(04).
       01  WS-POLICY-TABLE.
           05  WS-POLICY-COUNT     PIC 9(04) VALUE 0.
           05  WS-POLICY-ENTRY OCCURS 200 TIMES.
               10  WS-PT-POLICY-NO PIC X(06).
               10  WS-PT-STATUS    PIC X(01).
               10  WS-PT-LIMIT     PIC 9(07)V99.
       01  WS-DATE-X               PIC X(08).
       01  WS-DATE-9 REDEFINES WS-DATE-X.
           05  WS-DATE-YYYY        PIC 9(04).
           05  WS-DATE-MM          PIC 9(02).
           05  WS-DATE-DD          PIC 9(02).
       01  WS-DAYS-VALUES          PIC X(24)
                                   VALUE '312831303130313130313031'.
       01  WS-DAYS-TABLE REDEFINES WS-DAYS-VALUES.
           05  WS-DAYS-IN-MONTH    PIC 9(02) OCCURS 12 TIMES.
       01  WS-DATE-WORK.
           05  WS-MAX-DAY          PIC 9(02).
           05  WS-QUOT             PIC 9(04).
           05  WS-REM-4            PIC 9(04).
           05  WS-REM-100          PIC 9(04).
           05  WS-REM-400          PIC 9(04).

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-TRANSACTION UNTIL TRAN-EOF
           PERFORM 3000-TERMINATE
           MOVE 0 TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           OPEN INPUT POLICY-FILE
           IF WS-POL-STATUS NOT = '00'
               DISPLAY 'CLMEDIT OPEN FAILED POLMAST ' WS-POL-STATUS
               PERFORM 9900-ABEND
           END-IF
           OPEN INPUT TRAN-FILE
           IF WS-TRN-STATUS NOT = '00'
               DISPLAY 'CLMEDIT OPEN FAILED TRANIN ' WS-TRN-STATUS
               PERFORM 9900-ABEND
           END-IF
           OPEN OUTPUT ACCEPT-FILE REJECT-FILE CONTROL-FILE
           IF WS-ACC-STATUS NOT = '00' OR WS-REJ-STATUS NOT = '00'
              OR WS-CTL-STATUS NOT = '00'
               DISPLAY 'CLMEDIT OPEN FAILED ON AN OUTPUT FILE'
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1100-LOAD-POLICIES
           PERFORM 2050-READ-TRANSACTION.

       1100-LOAD-POLICIES.
           PERFORM UNTIL POL-EOF
               READ POLICY-FILE
                   AT END
                       SET POL-EOF TO TRUE
                   NOT AT END
                       PERFORM 1110-ADD-POLICY-TO-TABLE
               END-READ
           END-PERFORM
           CLOSE POLICY-FILE.

       1110-ADD-POLICY-TO-TABLE.
           IF WS-POLICY-COUNT NOT < 200
               DISPLAY 'CLMEDIT POLICY TABLE FULL'
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-POLICY-COUNT
           MOVE PM-POLICY-NO TO WS-PT-POLICY-NO (WS-POLICY-COUNT)
           MOVE PM-POLICY-STATUS TO WS-PT-STATUS (WS-POLICY-COUNT)
           MOVE PM-COVERAGE-LIMIT TO WS-PT-LIMIT (WS-POLICY-COUNT).

       2000-PROCESS-TRANSACTION.
           ADD 1 TO WS-READ-CT
           PERFORM 2100-VALIDATE
           IF TRAN-VALID
               WRITE ACCEPT-OUT-REC FROM TRANSACTION-REC
               ADD 1 TO WS-ACCEPT-CT
           ELSE
               PERFORM 2900-WRITE-REJECT
           END-IF
           PERFORM 2050-READ-TRANSACTION.

       2050-READ-TRANSACTION.
           READ TRAN-FILE
               AT END
                   SET TRAN-EOF TO TRUE
           END-READ.

       2100-VALIDATE.
           SET TRAN-VALID TO TRUE
           MOVE SPACES TO WS-REASON
           IF NOT (TRN-ADD OR TRN-CHANGE OR TRN-DELETE)
               MOVE RC-BAD-ACTION TO WS-REASON
               SET TRAN-INVALID TO TRUE
           END-IF
           IF TRAN-VALID AND NOT TRN-DELETE
               PERFORM 2200-VALIDATE-ADD-OR-CHANGE
           END-IF.

       2200-VALIDATE-ADD-OR-CHANGE.
           IF TRN-AMOUNT NOT NUMERIC
               MOVE RC-AMOUNT-NOT-NUM TO WS-REASON
               SET TRAN-INVALID TO TRUE
           END-IF
           IF TRAN-VALID
               PERFORM 2300-CHECK-DATE
           END-IF
           IF TRAN-VALID
               PERFORM 2400-FIND-POLICY
               PERFORM 2500-CHECK-POLICY
           END-IF.

       2300-CHECK-DATE.
           MOVE TRN-CLAIM-DATE TO WS-DATE-X
           IF WS-DATE-X NOT NUMERIC
               PERFORM 2390-FLAG-BAD-DATE
           ELSE
               IF WS-DATE-MM < 1 OR WS-DATE-MM > 12
                   PERFORM 2390-FLAG-BAD-DATE
               ELSE
                   MOVE WS-DAYS-IN-MONTH (WS-DATE-MM) TO WS-MAX-DAY
                   IF WS-DATE-MM = 2
                       PERFORM 2310-ADJUST-FOR-LEAP-YEAR
                   END-IF
                   IF WS-DATE-DD < 1 OR WS-DATE-DD > WS-MAX-DAY
                       PERFORM 2390-FLAG-BAD-DATE
                   END-IF
               END-IF
           END-IF.

       2310-ADJUST-FOR-LEAP-YEAR.
           DIVIDE WS-DATE-YYYY BY 4 GIVING WS-QUOT
               REMAINDER WS-REM-4
           DIVIDE WS-DATE-YYYY BY 100 GIVING WS-QUOT
               REMAINDER WS-REM-100
           DIVIDE WS-DATE-YYYY BY 400 GIVING WS-QUOT
               REMAINDER WS-REM-400
           IF WS-REM-4 = 0 AND (WS-REM-100 NOT = 0 OR WS-REM-400 = 0)
               MOVE 29 TO WS-MAX-DAY
           END-IF.

       2390-FLAG-BAD-DATE.
           MOVE RC-BAD-DATE TO WS-REASON
           SET TRAN-INVALID TO TRUE.

       2400-FIND-POLICY.
           SET POLICY-NOT-FOUND TO TRUE
           PERFORM VARYING WS-SUB FROM 1 BY 1
               UNTIL WS-SUB > WS-POLICY-COUNT OR POLICY-FOUND
               IF WS-PT-POLICY-NO (WS-SUB) = TRN-POLICY-NO
                   SET POLICY-FOUND TO TRUE
                   MOVE WS-SUB TO WS-FOUND-SUB
               END-IF
           END-PERFORM.

       2500-CHECK-POLICY.
           EVALUATE TRUE
               WHEN POLICY-NOT-FOUND
                   MOVE RC-POLICY-NOT-FOUND TO WS-REASON
                   SET TRAN-INVALID TO TRUE
               WHEN WS-PT-STATUS (WS-FOUND-SUB) NOT = 'A'
                   MOVE RC-POLICY-INACTIVE TO WS-REASON
                   SET TRAN-INVALID TO TRUE
               WHEN TRN-AMOUNT-N > WS-PT-LIMIT (WS-FOUND-SUB)
                   MOVE RC-OVER-LIMIT TO WS-REASON
                   SET TRAN-INVALID TO TRUE
           END-EVALUATE.

       2900-WRITE-REJECT.
           MOVE SPACES TO REJECT-REC
           MOVE TRN-SEQ TO REJ-SEQ
           MOVE TRN-ACTION TO REJ-ACTION
           MOVE TRN-CLAIM-NO TO REJ-CLAIM-NO
           MOVE TRN-POLICY-NO TO REJ-POLICY-NO
           MOVE TRN-AMOUNT TO REJ-AMOUNT
           MOVE WS-REASON TO REJ-REASON
           WRITE REJECT-OUT-REC FROM REJECT-REC
           ADD 1 TO WS-REJECT-CT.

       3000-TERMINATE.
           MOVE SPACES TO CONTROL-REC
           INITIALIZE CONTROL-REC
           MOVE 'CLMEDIT' TO CTL-STEP
           MOVE WS-READ-CT TO CTL-READ
           MOVE WS-ACCEPT-CT TO CTL-ACCEPTED
           MOVE WS-REJECT-CT TO CTL-REJECTED
           WRITE CONTROL-REC
           IF WS-CTL-STATUS NOT = '00'
               DISPLAY 'CLMEDIT WRITE FAILED CTLEDIT ' WS-CTL-STATUS
               PERFORM 9900-ABEND
           END-IF
           CLOSE TRAN-FILE ACCEPT-FILE REJECT-FILE CONTROL-FILE
           DISPLAY 'CLMEDIT READ ' WS-READ-CT
                   ' ACCEPTED ' WS-ACCEPT-CT
                   ' REJECTED ' WS-REJECT-CT.

       9900-ABEND.
           MOVE 16 TO RETURN-CODE
           STOP RUN.
