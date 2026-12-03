      *****************************************************************
      * CLMREJ - REJECTED TRANSACTION RECORD, LRECL 80, RECFM FB
      * REASON IS A CODE FROM CLMERR
      *****************************************************************
       01  REJECT-REC.
           05  REJ-SEQ             PIC 9(04).
           05  REJ-ACTION          PIC X(01).
           05  REJ-CLAIM-NO        PIC X(07).
           05  REJ-POLICY-NO       PIC X(06).
           05  REJ-AMOUNT          PIC X(09).
           05  REJ-REASON          PIC X(02).
           05  FILLER              PIC X(51).
