*&---------------------------------------------------------------------*
*& Include          ZCQM001TOP
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& TABLE
*&---------------------------------------------------------------------*
TABLES: SSCRFIELDS.

*&---------------------------------------------------------------------*
*& Global
*&---------------------------------------------------------------------*
DATA: OK_CODE  TYPE SY-UCOMM,
      GV_SUBRC TYPE SY-SUBRC.

*&---------------------------------------------------------------------*
*& ALV
*&---------------------------------------------------------------------*
"ALV
DATA: GR_DOC TYPE REF TO CL_GUI_DOCKING_CONTAINER,
*      GR_CON TYPE REF TO CL_GUI_CUSTOM_CONTAINER,
      GR_ALV TYPE REF TO CL_GUI_ALV_GRID.
"sort
DATA: GS_SORT TYPE LINE OF LVC_T_SORT,
      GT_SORT LIKE TABLE OF GS_SORT.
"Field cat
DATA: GT_FCAT     TYPE LVC_T_FCAT,
      GS_FCAT     LIKE LINE OF GT_FCAT,
      GT_FCAT_OLD TYPE SLIS_T_FIELDCAT_ALV.
"Layout
DATA: GS_LAYO TYPE LVC_S_LAYO.


* EXCEL 자재코드  단가  가격단위  통화
DATA: BEGIN OF GT_UPLOAD OCCURS 0,
        WERKS      LIKE QPMK-WERKS, "플랜트
        GUELTIGAB  LIKE QPMK-GUELTIGAB, "효력시작일
        MKMNR      LIKE QPMK-MKMNR, "검사특성
        VSTEUERKZ  LIKE RMQSD-VSTEUERKZ, "제어지시자
        KURZTEXT   LIKE VSKT-KURZTEXT, "내역
        SORTFELD   LIKE QPMK-SORTFELD, "검색필드
        DUMMY10    LIKE QPMK-DUMMY10, "정보필드1
        DUMMY20    LIKE QPMK-DUMMY20, "정보필드2
        DUMMY40    LIKE QPMK-DUMMY40, "정보필드3
        "기타언어
*        SPRACHE    LIKE VSKT-SPRACHE, "언어
        SPRTEXT    LIKE VSKT-KURZTEXT, "내역
        "검사방법
        PMTNR      LIKE RMQSD-PMTNR, "검사방법
        KAWERK     LIKE RMQSD-PMWERK, "검사방법 플랜트
        PMVERSION  LIKE RMQSD-PMVERSION, "검사방법번호
        "수량데이터
        STELLEN    LIKE QPMK-STELLEN, "소수점
        MASSEINHSW LIKE RMQSD-MASSEINHSW, "수량값의 관리단위 T006A-MSEHI,
        SOLLWERT   LIKE QFLTP-SOLLWERT, "수량값의 목표값
        TOLERANZUN LIKE QFLTP-TOLERANZUN, "수량값의하한선값
        TOLERANZOB LIKE QFLTP-TOLERANZOB, "수량값의상한선값
        "카탈로그
        AUSWMENGE1 LIKE QPMZ-AUSWMENGE2, "선택세트
        AUSWMGWRK1 LIKE QPMZ-AUSWMGWRK2, "선택세트 플랜트
        CODEGRQUAL LIKE QPMK-CODEGRQUAL, "결함코드그룹
        CODEQUAL   LIKE QPMK-CODEQUAL, "결함코드
      END OF GT_UPLOAD,
      GS_UPLOAD LIKE LINE OF GT_UPLOAD.

DATA: BEGIN OF GT_LIST OCCURS 0,
        STATUS_ICON(4),
        MESSAGE(255),
        WERKS          LIKE QPMK-WERKS, "플랜트
        GUELTIGAB      LIKE QPMK-GUELTIGAB, "효력시작일
        MKMNR          LIKE QPMK-MKMNR, "검사특성
        VSTEUERKZ      LIKE RMQSD-VSTEUERKZ, "제어지시자
        LOEKZ          LIKE QPMK-LOEKZ, "상태1 코드
        KONSISTENT     LIKE QPMK-KONSISTENT, "상태2 코드
        KURZTEXT       LIKE VSKT-KURZTEXT, "내역
        SORTFELD       LIKE QPMK-SORTFELD, "검색필드
        DUMMY10        LIKE QPMK-DUMMY10, "정보필드1
        DUMMY20        LIKE QPMK-DUMMY20, "정보필드2
        DUMMY40        LIKE QPMK-DUMMY40, "정보필드3
        "기타언어
*        SPRACHE        LIKE VSKT-SPRACHE, "언어
        SPRTEXT        LIKE VSKT-KURZTEXT, "내역
        "검사방법
        PMTNR          LIKE RMQSD-PMTNR, "검사방법
        KAWERK         LIKE RMQSD-PMWERK, "검사방법 플랜트
        PMVERSION      LIKE RMQSD-PMVERSION, "검사방법번호
        "수량데이터
        STELLEN        LIKE RMQSD-WSPR, "QPMK-STELLEN, "소수점 bdc값 컨버트 오류로 char1임의 사용
        MASSEINHSW     LIKE RMQSD-MASSEINHSW, "수량값의 관리단위 T006A-MSEHI,
        SOLLWERT       LIKE QFLTP-SOLLWERT, "수량값의 목표값
        TOLERANZUN     LIKE QFLTP-TOLERANZUN, "수량값의하한선값
        TOLERANZOB     LIKE QFLTP-TOLERANZOB, "수량값의상한선값
        "카탈로그
        AUSWMENGE1     LIKE QPMZ-AUSWMENGE2, "선택세트
        AUSWMGWRK1     LIKE QPMZ-AUSWMGWRK2, "선택세트 플랜트
        CODEGRQUAL     LIKE QPMK-CODEGRQUAL, "결함코드그룹
        CODEQUAL       LIKE QPMK-CODEQUAL, "결함코드
      END OF GT_LIST,
      GS_LIST LIKE LINE OF GT_LIST.


*&---------------------------------------------------------------------*
*& EXCEL UPLOAD
*&---------------------------------------------------------------------*
DATA: GV_FILE  TYPE RLGRAP-FILENAME,
      GV_CHCK,
      "excel 데이터용
      GT_EXCEL TYPE TABLE OF ALSMEX_TABLINE,
      GS_EXCEL TYPE ALSMEX_TABLINE.
*FIELD-SYMBOLS: <FS_EXCEL>.

*&---------------------------------------------------------------------*
*& BDC
*&---------------------------------------------------------------------*
DATA: GT_BDCDATA TYPE TABLE OF BDCDATA,
      GS_BDCDATA TYPE BDCDATA,
      " 메시지 테이블
      GT_MESSAGE TYPE TABLE OF BDCMSGCOLL,
      GS_MESSAGE TYPE BDCMSGCOLL,
      " 옵션
      GS_OPTION  TYPE CTU_PARAMS,
      GT_OPTION  LIKE TABLE OF GS_OPTION.


*&---------------------------------------------------------------------*
*& SEARCH CONDITION
*&---------------------------------------------------------------------*
* 검색조건
SELECTION-SCREEN BEGIN OF BLOCK B01 WITH FRAME TITLE TEXT-T01.

  PARAMETERS: P_FNAME TYPE RLGRAP-FILENAME,
              P_BATCH TYPE CTU_MODE AS LISTBOX
                                             VISIBLE LENGTH 20
                                             DEFAULT 'N'
                                             OBLIGATORY,
              P_CHECK TYPE CHAR1 AS CHECKBOX DEFAULT 'X'.

SELECTION-SCREEN END OF BLOCK B01.

* EXCEL BUTTON
SELECTION-SCREEN FUNCTION KEY 1.
