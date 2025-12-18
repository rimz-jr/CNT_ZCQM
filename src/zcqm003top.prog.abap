*&---------------------------------------------------------------------*
*& Include          ZCQM003TOP
*&---------------------------------------------------------------------*
DATA: GS_QALS TYPE QALS.
DATA: GV_SUBRC TYPE SY-SUBRC.

*&---------------------------------------------------------------------*
*& SEARCH CONDITION
*&---------------------------------------------------------------------*
* 검색조건
SELECTION-SCREEN BEGIN OF BLOCK B01 WITH FRAME TITLE TEXT-T01.

  PARAMETERS: P_QPLOS TYPE QALS-PRUEFLOS MEMORY ID QLS,
              P_FNAME TYPE RLGRAP-FILENAME.


SELECTION-SCREEN END OF BLOCK B01.
