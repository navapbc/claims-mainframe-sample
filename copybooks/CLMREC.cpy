      *****************************************************************
      * CLMREC - CLAIM MASTER RECORD, LRECL 80, RECFM FB
      * KEY IS CM-CLAIM-NO, ASCENDING
      * STATUS IS PENDING, APPROVED OR DENIED
      *****************************************************************
       01  CLAIM-MASTER-REC.
           05  CM-CLAIM-NO         PIC X(07).
           05  CM-POLICY-NO        PIC X(06).
           05  CM-CLAIM-DATE       PIC X(08).
           05  CM-AMOUNT           PIC 9(07)V99.
           05  CM-STATUS           PIC X(08).
           05  FILLER              PIC X(42).
