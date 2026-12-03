      *****************************************************************
      * CLMCTL - CONTROL TOTALS RECORD, LRECL 80, RECFM FB
      * ONE RECORD PER STEP. CLMEDIT FILLS READ, ACCEPTED, REJECTED.
      * CLMUPDT FILLS ACCEPTED, REJECTED, ADDED, CHANGED, DELETED.
      *****************************************************************
       01  CONTROL-REC.
           05  CTL-STEP            PIC X(08).
           05  CTL-READ            PIC 9(05).
           05  CTL-ACCEPTED        PIC 9(05).
           05  CTL-REJECTED        PIC 9(05).
           05  CTL-ADDED           PIC 9(05).
           05  CTL-CHANGED         PIC 9(05).
           05  CTL-DELETED         PIC 9(05).
           05  FILLER              PIC X(42).
