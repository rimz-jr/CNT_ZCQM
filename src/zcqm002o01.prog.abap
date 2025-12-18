*&---------------------------------------------------------------------*
*& Include          ZCQM001O01
*&---------------------------------------------------------------------*
MODULE STATUS_0100 OUTPUT.
  DATA: LS_FCODE TYPE SY-UCOMM,
        LT_FCODE LIKE TABLE OF LS_FCODE.

  IF P_CHECK IS INITIAL.
    LS_FCODE = 'CREATE'.
    APPEND LS_FCODE TO LT_FCODE.
  ENDIF.
  SET PF-STATUS 'S0100' EXCLUDING LT_FCODE.
  SET TITLEBAR 'T0100'.
ENDMODULE.
*&---------------------------------------------------------------------*
*& Module INIT_ALV OUTPUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
MODULE INIT_ALV OUTPUT.
  IF GR_DOC IS INITIAL.
    PERFORM SET_GRID.
    PERFORM SET_FIELDCATALOG.
    PERFORM EXCLUDE_TOOLBAR.
    PERFORM SET_LAYOUT.
    PERFORM DISPLAY_ALV.
  ENDIF.
ENDMODULE.
