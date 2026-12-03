      *****************************************************************
      * CLMERR - REJECT REASON CODES AND THEIR TEXT
      *****************************************************************
       01  REASON-CODES.
           05  RC-POLICY-NOT-FOUND PIC X(02) VALUE '01'.
           05  RC-AMOUNT-NOT-NUM   PIC X(02) VALUE '02'.
           05  RC-BAD-ACTION       PIC X(02) VALUE '03'.
           05  RC-BAD-DATE         PIC X(02) VALUE '04'.
           05  RC-CLAIM-EXISTS     PIC X(02) VALUE '05'.
           05  RC-CLAIM-MISSING    PIC X(02) VALUE '06'.
           05  RC-POLICY-INACTIVE  PIC X(02) VALUE '07'.
           05  RC-OVER-LIMIT       PIC X(02) VALUE '08'.
       01  REASON-TEXT-VALUES.
           05  FILLER PIC X(32) VALUE '01POLICY NOT FOUND'.
           05  FILLER PIC X(32) VALUE '02AMOUNT NOT NUMERIC'.
           05  FILLER PIC X(32) VALUE '03INVALID ACTION CODE'.
           05  FILLER PIC X(32) VALUE '04INVALID CLAIM DATE'.
           05  FILLER PIC X(32) VALUE '05CLAIM ALREADY ON FILE'.
           05  FILLER PIC X(32) VALUE '06CLAIM NOT ON FILE'.
           05  FILLER PIC X(32) VALUE '07POLICY NOT ACTIVE'.
           05  FILLER PIC X(32) VALUE '08AMOUNT OVER COVERAGE LIMIT'.
       01  REASON-TEXT-TABLE REDEFINES REASON-TEXT-VALUES.
           05  RT-ENTRY OCCURS 8 TIMES.
               10  RT-CODE         PIC X(02).
               10  RT-TEXT         PIC X(30).
