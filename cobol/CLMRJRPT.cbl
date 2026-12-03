       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLMRJRPT.
      *****************************************************************
      * CLMRJRPT - REJECTED TRANSACTIONS REPORT
      *
      * READS THE REJECTED TRANSACTIONS FROM CLMEDIT AND CLMUPDT,
      * SORTED BY REASON CODE THEN SEQUENCE NUMBER. PRINTS ONE LINE
      * PER REJECT WITH THE REASON TEXT, A SUBTOTAL FOR EACH REASON
      * AND THE TOTAL NUMBER OF REJECTS.
      *
      * DD NAMES  RUNDATE  RUN DATE CARD, YYYYMMDD, INPUT
      *           REJSORT  SORTED REJECTS, INPUT
      *           REPORT2  THE REPORT, OUTPUT, 132 COLUMNS
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RUNDATE-FILE ASSIGN TO RUNDATE
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RUN-STATUS.
           SELECT REJECT-FILE ASSIGN TO REJSORT
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-REJ-STATUS.
           SELECT REPORT-FILE ASSIGN TO REPORT2
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-RPT-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  RUNDATE-FILE.
       01  RUNDATE-REC             PIC X(80).
       FD  REJECT-FILE.
           COPY CLMREJ.
       FD  REPORT-FILE.
       01  REPORT-REC              PIC X(132).

       WORKING-STORAGE SECTION.
           COPY CLMERR.
       01  WS-FILE-STATUSES.
           05  WS-RUN-STATUS       PIC X(02).
           05  WS-REJ-STATUS       PIC X(02).
           05  WS-RPT-STATUS       PIC X(02).
       01  WS-SWITCHES.
           05  WS-REJ-EOF-SW       PIC X(01) VALUE 'N'.
               88  REJECT-EOF      VALUE 'Y'.
       01  WS-RUN-DATE-X           PIC X(08).
       01  WS-RUN-DATE-PARTS REDEFINES WS-RUN-DATE-X.
           05  RD-YYYY             PIC X(04).
           05  RD-MM               PIC X(02).
           05  RD-DD               PIC X(02).
       01  WS-PAGE-CONTROL.
           05  WS-PAGE-NO          PIC 9(04) VALUE 0.
           05  WS-LINE-CT          PIC 9(03) VALUE 99.
           05  WS-LINES-PER-PAGE   PIC 9(03) VALUE 55.
       01  WS-PREV-REASON          PIC X(02) VALUE SPACES.
       01  WS-TOTALS.
           05  WS-REASON-CT        PIC 9(05) VALUE 0.
           05  WS-TOTAL-CT         PIC 9(05) VALUE 0.
       01  WS-REASON-TEXT          PIC X(30).
       01  WS-SUB                  PIC 9(02).

       01  HEADING-1.
           05  FILLER              PIC X(28)
                                   VALUE 'REJECTED TRANSACTIONS REPORT'.
           05  FILLER              PIC X(05) VALUE SPACES.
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
           05  FILLER              PIC X(06) VALUE 'SEQ'.
           05  FILLER              PIC X(08) VALUE 'ACTION'.
           05  FILLER              PIC X(11) VALUE 'CLAIM NO'.
           05  FILLER              PIC X(09) VALUE 'POLICY'.
           05  FILLER              PIC X(08) VALUE 'REASON'.
           05  FILLER              PIC X(11) VALUE 'DESCRIPTION'.
       01  DETAIL-LINE.
           05  DL-SEQ              PIC X(04).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  DL-ACTION           PIC X(06).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  DL-CLAIM-NO         PIC X(07).
           05  FILLER              PIC X(04) VALUE SPACES.
           05  DL-POLICY-NO        PIC X(06).
           05  FILLER              PIC X(03) VALUE SPACES.
           05  DL-REASON           PIC X(02).
           05  FILLER              PIC X(06) VALUE SPACES.
           05  DL-TEXT             PIC X(30).
       01  REASON-TOTAL-LINE.
           05  FILLER              PIC X(08) VALUE SPACES.
           05  FILLER              PIC X(11) VALUE '*** REASON '.
           05  RT-REASON-OUT       PIC X(02).
           05  FILLER              PIC X(02) VALUE ': '.
           05  RT-COUNT-OUT        PIC ZZ,ZZ9.
           05  FILLER              PIC X(08) VALUE ' REJECTS'.
       01  GRAND-TOTAL-LINE.
           05  FILLER              PIC X(08) VALUE SPACES.
           05  FILLER              PIC X(22)
                                   VALUE '*** TOTAL REJECTS:    '.
           05  GT-COUNT            PIC ZZ,ZZ9.
       01  BLANK-LINE              PIC X(01) VALUE SPACE.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-REJECT UNTIL REJECT-EOF
           PERFORM 3000-FINISH
           MOVE 0 TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           OPEN INPUT RUNDATE-FILE REJECT-FILE
           IF WS-RUN-STATUS NOT = '00' OR WS-REJ-STATUS NOT = '00'
               DISPLAY 'CLMRJRPT OPEN FAILED ON AN INPUT FILE'
               PERFORM 9900-ABEND
           END-IF
           OPEN OUTPUT REPORT-FILE
           IF WS-RPT-STATUS NOT = '00'
               DISPLAY 'CLMRJRPT OPEN FAILED REPORT2 ' WS-RPT-STATUS
               PERFORM 9900-ABEND
           END-IF
           READ RUNDATE-FILE
               AT END
                   DISPLAY 'CLMRJRPT RUNDATE CARD IS EMPTY'
                   PERFORM 9900-ABEND
           END-READ
           MOVE RUNDATE-REC (1:8) TO WS-RUN-DATE-X
           MOVE RD-YYYY TO H1-YYYY
           MOVE RD-MM TO H1-MM
           MOVE RD-DD TO H1-DD
           PERFORM 1100-READ-REJECT.

       1100-READ-REJECT.
           READ REJECT-FILE
               AT END
                   SET REJECT-EOF TO TRUE
           END-READ.

       2000-PROCESS-REJECT.
           IF WS-PREV-REASON = SPACES
               MOVE REJ-REASON TO WS-PREV-REASON
           END-IF
           IF REJ-REASON NOT = WS-PREV-REASON
               PERFORM 2200-PRINT-REASON-TOTAL
               MOVE REJ-REASON TO WS-PREV-REASON
           END-IF
           PERFORM 2100-PRINT-DETAIL
           ADD 1 TO WS-REASON-CT WS-TOTAL-CT
           PERFORM 1100-READ-REJECT.

       2100-PRINT-DETAIL.
           IF WS-LINE-CT NOT < WS-LINES-PER-PAGE
               PERFORM 2900-PRINT-HEADINGS
           END-IF
           PERFORM 2150-FIND-REASON-TEXT
           MOVE REJ-SEQ TO DL-SEQ
           EVALUATE REJ-ACTION
               WHEN 'A'
                   MOVE 'ADD' TO DL-ACTION
               WHEN 'C'
                   MOVE 'CHANGE' TO DL-ACTION
               WHEN 'D'
                   MOVE 'DELETE' TO DL-ACTION
               WHEN OTHER
                   MOVE REJ-ACTION TO DL-ACTION
           END-EVALUATE
           MOVE REJ-CLAIM-NO TO DL-CLAIM-NO
           MOVE REJ-POLICY-NO TO DL-POLICY-NO
           MOVE REJ-REASON TO DL-REASON
           MOVE WS-REASON-TEXT TO DL-TEXT
           WRITE REPORT-REC FROM DETAIL-LINE
           ADD 1 TO WS-LINE-CT.

       2150-FIND-REASON-TEXT.
           MOVE 'UNKNOWN REASON' TO WS-REASON-TEXT
           PERFORM VARYING WS-SUB FROM 1 BY 1 UNTIL WS-SUB > 8
               IF RT-CODE (WS-SUB) = REJ-REASON
                   MOVE RT-TEXT (WS-SUB) TO WS-REASON-TEXT
               END-IF
           END-PERFORM.

       2200-PRINT-REASON-TOTAL.
           MOVE WS-PREV-REASON TO RT-REASON-OUT
           MOVE WS-REASON-CT TO RT-COUNT-OUT
           WRITE REPORT-REC FROM REASON-TOTAL-LINE
           WRITE REPORT-REC FROM BLANK-LINE
           ADD 2 TO WS-LINE-CT
           MOVE 0 TO WS-REASON-CT.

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
           IF WS-TOTAL-CT = 0
               PERFORM 2900-PRINT-HEADINGS
               MOVE 'NO REJECTED TRANSACTIONS' TO REPORT-REC
               WRITE REPORT-REC
           ELSE
               PERFORM 2200-PRINT-REASON-TOTAL
               MOVE WS-TOTAL-CT TO GT-COUNT
               WRITE REPORT-REC FROM GRAND-TOTAL-LINE
           END-IF
           CLOSE RUNDATE-FILE REJECT-FILE REPORT-FILE.

       9900-ABEND.
           MOVE 16 TO RETURN-CODE
           STOP RUN.
