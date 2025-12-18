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
DATA: OK_CODE    TYPE SY-UCOMM,
      GV_SUBRC   TYPE SY-SUBRC,
      GT_EXCLUDE TYPE UI_FUNCTIONS..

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
        "초기화면
        MATNR      LIKE RC27M-MATNR, "자재번호
        WERKS      LIKE RC27M-WERKS, "플랜트
        STTAG      LIKE RC271-STTAG, " 주요일자
        "헤더 세부사항
        VERWE      LIKE PLKOD-VERWE, "용도
        STATU      LIKE PLKOD-STATU, "상태
        PLNME      LIKE PLKOD-PLNME, "TL단위
        SLWBEZ     LIKE PLKOD-SLWBEZ, "검사포인트
*        QDYNHEAD   LIKE PLKOD-QDYNHEAD, "동적수정레벨
        QDYNREGEL  LIKE PLKOD-QDYNREGEL, "동적수정규칙
        "작업개요
        VORNR      LIKE PLPOD-VORNR, "작업번호
        STEUS      LIKE PLPOD-STEUS, "제어키
        LTXA1      LIKE PLPOD-LTXA1, "내역
        "특성 개요
        MERKNR     LIKE PLMKB-MERKNR, "특성번호
        VERWMERKM  LIKE PLMKB-VERWMERKM, "마스터검사특성
        PLMKB      LIKE PLMKB-QPMK_WERKS, "검사특성 플랜트
        MKVERSION  LIKE PLMKB-MKVERSION, "검사특성 버전
        KURZTEXT   LIKE PLMKB-KURZTEXT, "특성내역
        PMTNR      LIKE PLMKB-PMETHODE, "검사방법
        KAWERK     LIKE PLMKB-QMTB_WERKS, "검사방법 플랜트
        PMVERSION  LIKE PLMKB-PMTVERSION, "검사방법 버전
        STICHPRVER LIKE PLMKB-STICHPRVER, "표본추출 절차
        STELLEN    LIKE PLMKB-STELLEN, "수량값의 소수자리수
        MASSEINHSW LIKE RQPAS-MASSEINHSW, "수량값의 관리 단위
        SOLLWERT   LIKE QFLTP-SOLLWERT, "수량값의 목표값
        TOLERANZUN LIKE QFLTP-TOLERANZUN, "수량값의 하한선값
        TOLERANZOB LIKE QFLTP-TOLERANZOB, "수량값의 상한선값
        AUSWMENGE1 LIKE PLMKB-AUSWMENGE1, "선택세트
        AUSWMGWRK1 LIKE PLMKB-AUSWMGWRK1, "선택세트 플랜트
        DUMMY10    LIKE PLMKB-DUMMY10, "정보필드 1
        DUMMY20    LIKE PLMKB-DUMMY20, "정보필드 2
        DUMMY40    LIKE PLMKB-DUMMY40, "정보필드 3
      END OF GT_UPLOAD,
      GS_UPLOAD LIKE LINE OF GT_UPLOAD.

DATA: BEGIN OF GT_LIST OCCURS 0,
        MARK,
        STATUS_ICON(4),
        MESSAGE(255),
        "초기화면
        MATNR          LIKE RC27M-MATNR, "자재번호
        WERKS          LIKE RC27M-WERKS, "플랜트
        STTAG          LIKE RC271-STTAG, " 주요일자
        "헤더 세부사항
        VERWE          LIKE PLKOD-VERWE, "용도
        STATU          LIKE PLKOD-STATU, "상태
        PLNME          LIKE PLKOD-PLNME, "TL단위
        SLWBEZ         LIKE PLKOD-SLWBEZ, "검사포인트
*        QDYNHEAD   LIKE PLKOD-QDYNHEAD, "동적수정레벨
        QDYNREGEL      LIKE PLKOD-QDYNREGEL, "동적수정규칙
        "작업개요
        VORNR          LIKE PLPOD-VORNR, "작업번호
        STEUS          LIKE PLPOD-STEUS, "제어키
        LTXA1          LIKE PLPOD-LTXA1, "내역
        "특성 개요
        MERKNR         LIKE PLMKB-MERKNR, "특성번호
        VERWMERKM      LIKE PLMKB-VERWMERKM, "마스터검사특성
        PLMKB          LIKE PLMKB-QPMK_WERKS, "검사특성 플랜트
        MKVERSION      LIKE PLMKB-MKVERSION, "검사특성 버전
        KURZTEXT       LIKE PLMKB-KURZTEXT, "특성내역
        PMTNR          LIKE PLMKB-PMETHODE, "검사방법
        KAWERK         LIKE PLMKB-QMTB_WERKS, "검사방법 플랜트
        PMVERSION      LIKE PLMKB-PMTVERSION, "검사방법 버전
        STICHPRVER     LIKE PLMKB-STICHPRVER, "표본추출 절차
        STELLEN        LIKE PLMKB-STELLEN, "수량값의 소수자리수
        MASSEINHSW     LIKE RQPAS-MASSEINHSW, "수량값의 관리 단위
        SOLLWERT       LIKE QFLTP-SOLLWERT, "수량값의 목표값
        TOLERANZUN     LIKE QFLTP-TOLERANZUN, "수량값의 하한선값
        TOLERANZOB     LIKE QFLTP-TOLERANZOB, "수량값의 상한선값
        AUSWMENGE1     LIKE PLMKB-AUSWMENGE1, "선택세트
        AUSWMGWRK1     LIKE PLMKB-AUSWMGWRK1, "선택세트 플랜트
        DUMMY10        LIKE PLMKB-DUMMY10, "정보필드 1
        DUMMY20        LIKE PLMKB-DUMMY20, "정보필드 2
        DUMMY40        LIKE PLMKB-DUMMY40, "정보필드 3
        CELLTAB        TYPE LVC_T_SCOL, "Cell color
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
