*&---------------------------------------------------------------------*
*& Report ZCQM0001
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZCQM001 MESSAGE-ID ZCQM01.

INCLUDE ZCQM001TOP.
INCLUDE ZCQM001C01.
INCLUDE ZCQM001O01.
INCLUDE ZCQM001I01.
INCLUDE ZCQM001F01.

*--------------------------------------------------------------------*
* INITIALIZATION
*--------------------------------------------------------------------*
INITIALIZATION.
  PERFORM INITIALIZATION.


*----------------------------------------------------------------------*
* AT SELECTION-SCREEN
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  PERFORM  AT_SELECTION_SCREEN.


*----------------------------------------------------------------------*
* AT SELECTION-SCREEN OUTPUT
*----------------------------------------------------------------------*
AT SELECTION-SCREEN OUTPUT.
*  PERFORM SELECTION_SCREEN_OUTPUT.


*&--------------------------------------------------------------------*
*& AT SELECTION-SCREEN ON VALUE-REQUEST
*&--------------------------------------------------------------------*
AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_FNAME.
  PERFORM VALUE_REQUEST_P_FNAME.

*--------------------------------------------------------------------*
* START-OF-SELECTION
*--------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM START_OF_SELECTION.

  CHECK GV_SUBRC IS INITIAL.

  IF P_CHECK IS INITIAL.
    PERFORM CHECK_ERROR TABLES GT_LIST.

    CHECK GV_SUBRC IS INITIAL.

    LOOP AT GT_LIST INTO GS_LIST.
      PERFORM BDC_DATA_SET CHANGING GS_LIST.
      MODIFY GT_LIST FROM GS_LIST.
    ENDLOOP.
    CALL SCREEN 0100.
  ELSE.
    CALL SCREEN 0100.
  ENDIF.
