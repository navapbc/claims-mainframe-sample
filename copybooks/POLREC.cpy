      *****************************************************************
      * POLREC - POLICY MASTER RECORD, LRECL 80, RECFM FB
      * KEY IS PM-POLICY-NO, ASCENDING
      *****************************************************************
       01  POLICY-MASTER-REC.
           05  PM-POLICY-NO        PIC X(06).
           05  PM-HOLDER-NAME      PIC X(20).
           05  PM-POLICY-STATUS    PIC X(01).
               88  PM-ACTIVE       VALUE 'A'.
           05  PM-COVERAGE-LIMIT   PIC 9(07)V99.
           05  FILLER              PIC X(44).
