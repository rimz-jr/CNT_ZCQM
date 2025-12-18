*&---------------------------------------------------------------------*
*& Report ZCQM011
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZCQM011 MESSAGE-ID ZCQM01.

INCLUDE ZCQM011TOP.
INCLUDE ZCQM011C01.
INCLUDE ZCQM011O01.
INCLUDE ZCQM011I01.
INCLUDE ZCQM011F01.

*--------------------------------------------------------------------*
* INITIALIZATION
*--------------------------------------------------------------------*
INITIALIZATION.
  PERFORM INITIALIZATION.


*----------------------------------------------------------------------*
* AT SELECTION-SCREEN
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
*  PERFORM  AT_SELECTION_SCREEN.


*----------------------------------------------------------------------*
* AT SELECTION-SCREEN OUTPUT
*----------------------------------------------------------------------*
AT SELECTION-SCREEN OUTPUT.
*  PERFORM SELECTION_SCREEN_OUTPUT.


*&--------------------------------------------------------------------*
*& AT SELECTION-SCREEN ON VALUE-REQUEST
*&--------------------------------------------------------------------*
*AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_FNAME.
*  PERFORM VALUE_REQUEST_P_FNAME.

*--------------------------------------------------------------------*
* START-OF-SELECTION
*--------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM GET_DATA.

  IF GT_LIST[] IS NOT INITIAL.
    CALL SCREEN 0100.
  ELSE.
    MESSAGE S003 DISPLAY LIKE 'E'. "데이터가 없습니다.
  ENDIF.
