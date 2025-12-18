*&---------------------------------------------------------------------*
*& Report ZCQM003
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZCQM003 MESSAGE-ID ZCQM01..


INCLUDE ZCQM003TOP.
*INCLUDE ZCQM003C01.
*INCLUDE ZCQM003O01.
*INCLUDE ZCQM003I01.
INCLUDE ZCQM003F01.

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
AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_FNAME.
  PERFORM VALUE_REQUEST_P_FNAME.

*--------------------------------------------------------------------*
* START-OF-SELECTION
*--------------------------------------------------------------------*
START-OF-SELECTION.
*  PERFORM START_OF_SELECTION.
  PERFORM CHECK_VALIDATION.
  CHECK GV_SUBRC IS INITIAL.
  PERFORM SET_EXCEL_OLE.
