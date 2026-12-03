       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLMRPT.
      *****************************************************************
      * CLMRPT - CLAIMS STATUS REPORT
      *
      * READS THE CLAIM EXTRACT, SORTED BY STATUS THEN CLAIM DATE,
      * AND PRINTS ONE DETAIL LINE PER CLAIM WITH A SUBTOTAL EACH TIME
      * THE STATUS CHANGES AND A GRAND TOTAL AT THE END. THE LAST PAGE
      * CARRIES THE CONTROL TOTALS FROM CLMEDIT AND CLMUPDT AND SAYS
      * WHETHER THEY BALANCE.
      *
      * DD NAMES  RUNDATE  RUN DATE CARD, YYYYMMDD, INPUT
      *           CLMEXTR  SORTED CLAIM EXTRACT, INPUT
      *           CTLEDIT  CLMEDIT CONTROL TOTALS, INPUT
      *           CTLUPDT  CLMUPDT CONTROL TOTALS, INPUT
      *           REPORT1  THE REPORT, OUTPUT, 132 COLUMNS
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RUNDATE-FILE ASSIGN TO RUNDATE
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RUN-STATUS.
           SELECT EXTRACT-FILE ASSIGN TO CLMEXTR
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-EXT-STATUS.
           SELECT EDIT-CTL-FILE ASSIGN TO CTLEDIT
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-ECT-STATUS.
           SELECT UPDT-CTL-FILE ASSIGN TO CTLUPDT
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-UCT-STATUS.
           SELECT REPORT-FILE ASSIGN TO REPORT1
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RPT-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  RUNDATE-FILE.
       01  RUNDATE-REC             PIC X(80).
       FD  EXTRACT-FILE.
           COPY CLMREC.
       FD  EDIT-CTL-FILE.
       01  EDIT-CTL-REC            PIC X(80).
       FD  UPDT-CTL-FILE.
       01  UPDT-CTL-REC            PIC X(80).
       FD  REPORT-FILE.
       01  REPORT-REC              PIC X(132).

       WORKING-STORAGE SECTION.
           COPY CLMCTL.
       01  WS-FILE-STATUSES.
           05  WS-RUN-STATUS       PIC X(02).
           05  WS-EXT-STATUS       PIC X(02).
           05  WS-ECT-STATUS       PIC X(02).
           05  WS-UCT-STATUS       PIC X(02).
           05  WS-RPT-STATUS       PIC X(02).
       01  WS-SWITCHES.
           05  WS-EXT-EOF-SW       PIC X(01) VALUE 'N'.
               88  EXTRACT-EOF     VALUE 'Y'.
       01  WS-RUN-DATE-X           PIC X(08).
       01  WS-RUN-DATE-PARTS REDEFINES WS-RUN-DATE-X.
           05  RD-YYYY             PIC X(04).
           05  RD-MM               PIC X(02).
           05  RD-DD               PIC X(02).
       01  WS-PAGE-CONTROL.
           05  WS-PAGE-NO          PIC 9(04) VALUE 0.
           05  WS-LINE-CT          PIC 9(03) VALUE 99.
           05  WS-LINES-PER-PAGE   PIC 9(03) VALUE 55.
       01  WS-PREV-STATUS          PIC X(08) VALUE SPACES.
       01  WS-TOTALS.
           05  WS-STATUS-CT        PIC 9(05) VALUE 0.
           05  WS-STATUS-AMT       PIC 9(09)V99 VALUE 0.
           05  WS-GRAND-CT         PIC 9(05) VALUE 0.
           05  WS-GRAND-AMT        PIC 9(09)V99 VALUE 0.
       01  WS-CONTROL-WORK.
           05  WS-EDIT-READ        PIC 9(05) VALUE 0.
           05  WS-EDIT-REJECTED    PIC 9(05) VALUE 0.
           05  WS-UPDT-REJECTED    PIC 9(05) VALUE 0.
           05  WS-TOTAL-REJECTED   PIC 9(05) VALUE 0.
           05  WS-ADDED            PIC 9(05) VALUE 0.
           05  WS-CHANGED          PIC 9(05) VALUE 0.
           05  WS-DELETED          PIC 9(05) VALUE 0.
           05  WS-TOTAL-OUT        PIC 9(05) VALUE 0.

       01  HEADING-1.
           05  FILLER              PIC X(20)
                                   VALUE 'CLAIMS STATUS REPORT'.
           05  FILLER              PIC X(12) VALUE SPACES.
           05  FILLER              PIC X(09) VALUE 'RUN DATE '.
           05  H1-RUN-DATE.
               10  H1-YYYY         PIC X(04).
               10  FILLER          PIC X(01) VALUE '-'.
               10  H1-MM           PIC X(02).
               10  FILLER          PIC X(01) VALUE '-'.
               10  H1-DD           PIC X(02).
           05  FILLER              PIC X(10) VALUE SPACES.
           05  FILLER              PIC X(05) VALUE 'PAGE '.
           05  H1-PAGE             PIC ZZZ9.
       01  HEADING-2.
           05  FILLER              PIC X(11) VALUE 'CLAIM NO'.
           05  FILLER              PIC X(11) VALUE 'POLICY NO'.
           05  FILLER              PIC X(12) VALUE 'CLAIM DATE'.
           05  FILLER              PIC X(10) VALUE 'STATUS'.
           05  FILLER              PIC X(14) VALUE '        AMOUNT'.
       01  DETAIL-LINE.
           05  DL-CLAIM-NO         PIC X(07).
           05  FILLER              PIC X(04) VALUE SPACES.
           05  DL-POLICY-NO        PIC X(06).
           05  FILLER              PIC X(05) VALUE SPACES.
           05  DL-DATE.
               10  DL-YYYY         PIC X(04).
               10  FILLER          PIC X(01) VALUE '-'.
               10  DL-MM           PIC X(02).
               10  FILLER          PIC X(01) VALUE '-'.
               10  DL-DD           PIC X(02).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  DL-STATUS           PIC X(08).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  DL-AMOUNT           PIC Z,ZZZ,ZZ9.99.
       01  STATUS-TOTAL-LINE.
           05  FILLER              PIC X(11) VALUE SPACES.
           05  FILLER              PIC X(11) VALUE '*** STATUS '.
           05  ST-STATUS           PIC X(08).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  ST-COUNT            PIC ZZ,ZZ9.
           05  FILLER              PIC X(08) VALUE ' CLAIMS '.
           05  ST-AMOUNT           PIC ZZZ,ZZZ,ZZ9.99.
       01  GRAND-TOTAL-LINE.
           05  FILLER              PIC X(11) VALUE SPACES.
           05  FILLER              PIC X(21)
                                   VALUE '*** GRAND TOTAL:     '.
           05  GT-COUNT            PIC ZZ,ZZ9.
           05  FILLER              PIC X(08) VALUE ' CLAIMS '.
           05  GT-AMOUNT           PIC ZZZ,ZZZ,ZZ9.99.
       01  CONTROL-HEADING-LINE.
           05  FILLER              PIC X(14) VALUE 'CONTROL TOTALS'.
       01  CONTROL-LINE.
           05  CL-LABEL            PIC X(28).
           05  CL-VALUE            PIC ZZ,ZZ9.
       01  BALANCE-LINE.
           05  FILLER              PIC X(27)
                                   VALUE 'EDIT AND UPDATE TOTALS ARE'.
           05  BL-RESULT           PIC X(15).
       01  BLANK-LINE              PIC X(01) VALUE SPACE.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-CLAIM UNTIL EXTRACT-EOF
           PERFORM 3000-FINISH
           MOVE 0 TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           OPEN INPUT RUNDATE-FILE EXTRACT-FILE EDIT-CTL-FILE
                      UPDT-CTL-FILE
           IF WS-RUN-STATUS NOT = '00' OR WS-EXT-STATUS NOT = '00'
              OR WS-ECT-STATUS NOT = '00' OR WS-UCT-STATUS NOT = '00'
               DISPLAY 'CLMRPT OPEN FAILED ON AN INPUT FILE'
               PERFORM 9900-ABEND
           END-IF
           OPEN OUTPUT REPORT-FILE
           IF WS-RPT-STATUS NOT = '00'
               DISPLAY 'CLMRPT OPEN FAILED REPORT1 ' WS-RPT-STATUS
               PERFORM 9900-ABEND
           END-IF
           READ RUNDATE-FILE
               AT END
                   DISPLAY 'CLMRPT RUNDATE CARD IS EMPTY'
                   PERFORM 9900-ABEND
           END-READ
           MOVE RUNDATE-REC (1:8) TO WS-RUN-DATE-X
           MOVE RD-YYYY TO H1-YYYY
           MOVE RD-MM TO H1-MM
           MOVE RD-DD TO H1-DD
           PERFORM 1100-READ-EXTRACT.

       1100-READ-EXTRACT.
           READ EXTRACT-FILE
               AT END
                   SET EXTRACT-EOF TO TRUE
           END-READ.

       2000-PROCESS-CLAIM.
           IF WS-PREV-STATUS = SPACES
               MOVE CM-STATUS TO WS-PREV-STATUS
           END-IF
           IF CM-STATUS NOT = WS-PREV-STATUS
               PERFORM 2200-PRINT-STATUS-TOTAL
               MOVE CM-STATUS TO WS-PREV-STATUS
           END-IF
           PERFORM 2100-PRINT-DETAIL
           ADD 1 TO WS-STATUS-CT WS-GRAND-CT
           ADD CM-AMOUNT TO WS-STATUS-AMT WS-GRAND-AMT
           PERFORM 1100-READ-EXTRACT.

       2100-PRINT-DETAIL.
           IF WS-LINE-CT NOT < WS-LINES-PER-PAGE
               PERFORM 2900-PRINT-HEADINGS
           END-IF
           MOVE CM-CLAIM-NO TO DL-CLAIM-NO
           MOVE CM-POLICY-NO TO DL-POLICY-NO
           MOVE CM-CLAIM-DATE (1:4) TO DL-YYYY
           MOVE CM-CLAIM-DATE (5:2) TO DL-MM
           MOVE CM-CLAIM-DATE (7:2) TO DL-DD
           MOVE CM-STATUS TO DL-STATUS
           MOVE CM-AMOUNT TO DL-AMOUNT
           WRITE REPORT-REC FROM DETAIL-LINE
           ADD 1 TO WS-LINE-CT.

       2200-PRINT-STATUS-TOTAL.
           MOVE WS-PREV-STATUS TO ST-STATUS
           MOVE WS-STATUS-CT TO ST-COUNT
           MOVE WS-STATUS-AMT TO ST-AMOUNT
           WRITE REPORT-REC FROM STATUS-TOTAL-LINE
           WRITE REPORT-REC FROM BLANK-LINE
           ADD 2 TO WS-LINE-CT
           MOVE 0 TO WS-STATUS-CT WS-STATUS-AMT.

       2900-PRINT-HEADINGS.
           ADD 1 TO WS-PAGE-NO
           MOVE WS-PAGE-NO TO H1-PAGE
           IF WS-PAGE-NO > 1
               WRITE REPORT-REC FROM BLANK-LINE
           END-IF
           WRITE REPORT-REC FROM HEADING-1
           WRITE REPORT-REC FROM BLANK-LINE
           WRITE REPORT-REC FROM HEADING-2
           MOVE 3 TO WS-LINE-CT.

       3000-FINISH.
           IF WS-GRAND-CT = 0
               PERFORM 2900-PRINT-HEADINGS
               MOVE 'NO CLAIMS ON FILE' TO REPORT-REC
               WRITE REPORT-REC
           ELSE
               PERFORM 2200-PRINT-STATUS-TOTAL
               MOVE WS-GRAND-CT TO GT-COUNT
               MOVE WS-GRAND-AMT TO GT-AMOUNT
               WRITE REPORT-REC FROM GRAND-TOTAL-LINE
           END-IF
           PERFORM 3100-READ-CONTROL-TOTALS
           PERFORM 3200-PRINT-CONTROL-TOTALS
           CLOSE RUNDATE-FILE EXTRACT-FILE EDIT-CTL-FILE
                 UPDT-CTL-FILE REPORT-FILE.

       3100-READ-CONTROL-TOTALS.
           READ EDIT-CTL-FILE INTO CONTROL-REC
               AT END
                   DISPLAY 'CLMRPT CTLEDIT IS EMPTY'
                   PERFORM 9900-ABEND
           END-READ
           MOVE CTL-READ TO WS-EDIT-READ
           MOVE CTL-REJECTED TO WS-EDIT-REJECTED
           READ UPDT-CTL-FILE INTO CONTROL-REC
               AT END
                   DISPLAY 'CLMRPT CTLUPDT IS EMPTY'
                   PERFORM 9900-ABEND
           END-READ
           MOVE CTL-REJECTED TO WS-UPDT-REJECTED
           MOVE CTL-ADDED TO WS-ADDED
           MOVE CTL-CHANGED TO WS-CHANGED
           MOVE CTL-DELETED TO WS-DELETED
           COMPUTE WS-TOTAL-REJECTED = WS-EDIT-REJECTED
                                     + WS-UPDT-REJECTED
           COMPUTE WS-TOTAL-OUT = WS-TOTAL-REJECTED + WS-ADDED
                                + WS-CHANGED + WS-DELETED.

       3200-PRINT-CONTROL-TOTALS.
           WRITE REPORT-REC FROM BLANK-LINE
           WRITE REPORT-REC FROM CONTROL-HEADING-LINE
           MOVE 'TRANSACTIONS READ' TO CL-LABEL
           MOVE WS-EDIT-READ TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'REJECTED AT EDIT' TO CL-LABEL
           MOVE WS-EDIT-REJECTED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'REJECTED AT UPDATE' TO CL-LABEL
           MOVE WS-UPDT-REJECTED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'TOTAL REJECTED' TO CL-LABEL
           MOVE WS-TOTAL-REJECTED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'CLAIMS ADDED' TO CL-LABEL
           MOVE WS-ADDED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'CLAIMS CHANGED' TO CL-LABEL
           MOVE WS-CHANGED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           MOVE 'CLAIMS DELETED' TO CL-LABEL
           MOVE WS-DELETED TO CL-VALUE
           WRITE REPORT-REC FROM CONTROL-LINE
           IF WS-TOTAL-OUT = WS-EDIT-READ
               MOVE 'IN BALANCE' TO BL-RESULT
           ELSE
               MOVE 'OUT OF BALANCE' TO BL-RESULT
           END-IF
           WRITE REPORT-REC FROM BALANCE-LINE.

       9900-ABEND.
           MOVE 16 TO RETURN-CODE
           STOP RUN.
