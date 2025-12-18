*&---------------------------------------------------------------------*
*& Include          ZCQM009TOP
*&---------------------------------------------------------------------*










*&---------------------------------------------------------------------*
*& SEARCH CONDITION
*&---------------------------------------------------------------------*
* 검색조건
SELECTION-SCREEN BEGIN OF BLOCK B01 WITH FRAME TITLE TEXT-T01.

  PARAMETERS: P_WERK  TYPE QALS-WERK, "플랜트
              P_MATNR TYPE QALS-MATNR, "자재코드
              P_CHARG TYPE QALS-CHARG, "배치
              P_ART   TYPE QALS-ART,         "검사 유형
              P_CHECK TYPE CHAR1 AS CHECKBOX DEFAULT 'X'. "공휴일 제외

SELECTION-SCREEN END OF BLOCK B01.
