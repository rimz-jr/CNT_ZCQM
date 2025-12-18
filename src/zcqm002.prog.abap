*&---------------------------------------------------------------------*
*& Report ZCQM0002
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZCQM002 MESSAGE-ID ZCQM01.

INCLUDE ZCQM002TOP.
INCLUDE ZCQM002C01.
INCLUDE ZCQM002O01.
INCLUDE ZCQM002I01.
INCLUDE ZCQM002F01.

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

*  CHECK GV_SUBRC IS INITIAL. "유효성검사 제외 요청

  IF P_CHECK IS INITIAL.
*    PERFORM CHECK_ERROR TABLES GT_LIST.
*
*    CHECK GV_SUBRC IS INITIAL.

    LOOP AT GT_LIST INTO GS_LIST.
      GS_LIST-MARK = 'X'.
      MODIFY GT_LIST FROM GS_LIST TRANSPORTING MARK.
    ENDLOOP.

    PERFORM BDC_DATA_SET TABLES GT_LIST.

    CALL SCREEN 0100.
  ELSE.
    CALL SCREEN 0100.
  ENDIF.
