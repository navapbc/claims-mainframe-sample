      *****************************************************************
      * CLMTRN - CLAIM TRANSACTION RECORD, LRECL 80, RECFM FB
      * ACTION A = ADD, C = CHANGE, D = DELETE
      * AMOUNT IS 7 DIGITS AND 2 DECIMALS WITH NO DECIMAL POINT
      *****************************************************************
       01  TRANSACTION-REC.
           05  TRN-SEQ             PIC 9(04).
           05  TRN-ACTION          PIC X(01).
               88  TRN-ADD         VALUE 'A'.
               88  TRN-CHANGE      VALUE 'C'.
               88  TRN-DELETE      VALUE 'D'.
           05  TRN-CLAIM-NO        PIC X(07).
           05  TRN-POLICY-NO       PIC X(06).
           05  TRN-CLAIM-DATE      PIC X(08).
           05  TRN-AMOUNT          PIC X(09).
           05  TRN-AMOUNT-N        REDEFINES TRN-AMOUNT
                                   PIC 9(07)V99.
           05  TRN-STATUS          PIC X(08).
           05  FILLER              PIC X(37).
