*&---------------------------------------------------------------------*
*& Include          ZCQM011TOP
*&---------------------------------------------------------------------*


*&---------------------------------------------------------------------*
*& TABLE
*&---------------------------------------------------------------------*
TABLES: MARA, MARC, MAKT, T023T.

*&---------------------------------------------------------------------*
*& Global
*&---------------------------------------------------------------------*
DATA: OK_CODE  TYPE SY-UCOMM,
      GV_SUBRC TYPE SY-SUBRC.

*&---------------------------------------------------------------------*
*& ALV
*&---------------------------------------------------------------------*
"ALV
DATA: GR_DOC    TYPE REF TO CL_GUI_DOCKING_CONTAINER,
*      GR_CON TYPE REF TO CL_GUI_CUSTOM_CONTAINER,
      GR_SPLIT  TYPE REF TO CL_GUI_SPLITTER_CONTAINER,
      GR_TOP    TYPE REF TO CL_GUI_CONTAINER,
      GR_BOTTOM TYPE REF TO CL_GUI_CONTAINER,
      GR_DYNDOC TYPE REF TO CL_DD_DOCUMENT,
      GR_ALV    TYPE REF TO CL_GUI_ALV_GRID.
"sort
DATA: GS_SORT TYPE LINE OF LVC_T_SORT,
      GT_SORT LIKE TABLE OF GS_SORT.
"Field cat
DATA: GT_FCAT     TYPE LVC_T_FCAT,
      GS_FCAT     LIKE LINE OF GT_FCAT,
      GT_FCAT_OLD TYPE SLIS_T_FIELDCAT_ALV.
"Layout
DATA: GS_LAYO TYPE LVC_S_LAYO.

DATA: GS_VARIANT TYPE DISVARIANT.

DATA: BEGIN OF GT_LIST OCCURS 0,
        WERKS    LIKE MARC-WERKS, "플랜트
        NAME1    LIKE T001W-NAME1, "플랜트 내역
        MTART    LIKE MARA-MTART, "자재유형
        MTBEZ    LIKE T134T-MTBEZ, "자재유형 내역
        MATKL    LIKE MARA-MATKL, "자재그룹
        WGBEZ    LIKE T023T-WGBEZ, "자재그룹 내역
        MATNR    LIKE MARA-MATNR, "자재
        MAKTX    LIKE MAKT-MAKTX, "자재내역
        ERSDA    LIKE MARA-ERSDA, "자재 생성일
        MMSTA    LIKE MARC-MMSTA, "자재상태
        MTSTB    LIKE T141T-MTSTB, "자재상태내역
        XCHPF    LIKE MARC-XCHPF, "배치
        ICON_QM  LIKE ICON-ID, "QM뷰
        ICON_QS  LIKE ICON-ID, "품질재고
        ICON_01A LIKE ICON-ID,
        ICON_01C LIKE ICON-ID,
        ICON_05A LIKE ICON-ID,
        ICON_05C LIKE ICON-ID,
        ICON_04E LIKE ICON-ID,
        ICON_04F LIKE ICON-ID,
        PLNNR    LIKE PLKO-PLNNR, "TL입고_5
        CELLTAB  TYPE LVC_T_SCOL, "Cell color
      END OF GT_LIST,
      GS_LIST LIKE LINE OF GT_LIST.


*&---------------------------------------------------------------------*
*& SEARCH CONDITION
*&---------------------------------------------------------------------*
* 검색조건
SELECTION-SCREEN BEGIN OF BLOCK B01 WITH FRAME TITLE TEXT-T01.

  SELECT-OPTIONS: S_ERSDA FOR MARA-ERSDA,
                            S_WERKS FOR MARC-WERKS NO INTERVALS,
                            S_MTART FOR MARA-MTART,
                            S_MATKL FOR MARA-MATKL,
                            S_MATNR FOR MARA-MATNR,
                            S_MAKTX FOR MAKT-MAKTX.

SELECTION-SCREEN END OF BLOCK B01.

SELECTION-SCREEN BEGIN OF BLOCK B02 WITH FRAME TITLE TEXT-T02.

  PARAMETER P_VAR TYPE DISVARIANT-VARIANT MATCHCODE OBJECT CFB_H_PREF_LAYOUT DEFAULT '/DEFAULT'.

SELECTION-SCREEN END OF BLOCK B02.
