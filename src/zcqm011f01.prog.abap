*&---------------------------------------------------------------------*
*& Include          ZCQM011F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form INITIALIZATION
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM INITIALIZATION .

  S_ERSDA-SIGN = 'I'.
  S_ERSDA-OPTION = 'EQ'.

  "1달전
  CALL FUNCTION 'RP_CALC_DATE_IN_INTERVAL'
    EXPORTING
      DATE      = SY-DATUM
      DAYS      = '00'
      MONTHS    = '01'
      SIGNUM    = '-'
      YEARS     = '00'
    IMPORTING
      CALC_DATE = S_ERSDA-LOW.
  S_ERSDA-HIGH = SY-DATUM.
  APPEND S_ERSDA.

  S_WERKS-SIGN = 'I'.
  S_WERKS-OPTION = 'EQ'.
  S_WERKS-LOW = 'CTD1'.
  APPEND S_WERKS.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form GET_DATA
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM GET_DATA .
  DATA: LV_MAKTX TYPE MAKT-MAKTX,
        LV_MATKL TYPE MARA-MATKL,
        LT_LIST  LIKE TABLE OF GS_LIST.
  DATA: LS_CELLTAB TYPE LVC_S_SCOL.

*  LV_MAKTX = '%' && S_MAKTX-LOW && '%'.

  SELECT A~WERKS,   "플랜트
             F~NAME1,    "플랜트 내역
             B~MTART,   "자재 유형
             C~MTBEZ,   "자재 유형 내역
             B~MATKL,    "자재그룹
             G~WGBEZ,   "자재그룹 내역
             A~MATNR,   "자재 번호
             D~MAKTX,   "자재 내역
             B~ERSDA,   "자재 생성일
             A~MMSTA,   "플랜트별 자재 상태
             E~MTSTB,   "MM/PP 뷰로부터 자재상태 내역
             A~XCHPF "배치
    FROM MARC AS A
         INNER JOIN MARA AS B
                 ON B~MATNR = A~MATNR
         LEFT OUTER JOIN T134T AS C
                 ON C~MTART = B~MTART
                AND C~SPRAS = @SY-LANGU
         LEFT OUTER JOIN MAKT AS D
                 ON D~MATNR = B~MATNR
                AND D~SPRAS = @SY-LANGU
         LEFT OUTER JOIN T141T AS E
                 ON E~MMSTA = A~MMSTA
                AND E~SPRAS = @SY-LANGU
         LEFT OUTER JOIN T001W AS F
                 ON F~WERKS = A~WERKS
         LEFT OUTER JOIN T023T AS G
                 ON G~MATKL = B~MATKL AND G~SPRAS = @SY-LANGU
   WHERE A~MATNR IN @S_MATNR
     AND A~WERKS IN @S_WERKS
     AND B~MTART IN @S_MTART
     AND B~MATKL IN @S_MATKL
     AND B~ERSDA IN @S_ERSDA
*     AND D~MAKTX LIKE @LV_MAKTX
     AND D~MAKTX IN @S_MAKTX
     AND B~LVORM NE 'X'
    INTO CORRESPONDING FIELDS OF TABLE @GT_LIST.

  MOVE-CORRESPONDING GT_LIST[] TO LT_LIST.

  "QM뷰
  SELECT B~*
    FROM @LT_LIST AS A INNER JOIN
              MSTA AS B ON A~MATNR = B~MATNR AND B~STATM = 'Q'
    INTO TABLE @DATA(LT_MSTA).
  SORT LT_MSTA BY MATNR WERKS.

  "품질 재고
  SELECT B~*
    FROM @LT_LIST AS A INNER JOIN
          MARD AS B ON A~MATNR = B~MATNR AND A~WERKS = B~WERKS AND B~INSME <> 0
    INTO TABLE @DATA(LT_MARD).

  SORT LT_MARD BY MATNR WERKS.

  "검사활성(QMAT) 정보
  SELECT A~ART, A~MATNR, A~WERKS, A~AKTIV
    FROM QMAT AS A
            INNER JOIN @LT_LIST AS B
                    ON A~MATNR = B~MATNR
                  AND A~WERKS = B~WERKS
    WHERE A~AKTIV = 'X'
    INTO TABLE @DATA(LT_QMAT).

  SORT LT_QMAT BY MATNR WERKS.

  "TL용도_5
  SELECT B~MATNR, B~WERKS, A~PLNNR, A~PLNAL
    FROM PLKO AS A INNER JOIN
            MAPL AS B ON A~PLNTY = B~PLNTY AND A~PLNNR = B~PLNNR INNER JOIN
            @LT_LIST AS C ON B~MATNR = C~MATNR AND B~WERKS = C~WERKS
    WHERE A~VERWE = '5'
        AND  A~LOEKZ <> 'X'
        AND A~PLNTY = 'Q'
        AND A~DELKZ <> 'X'
        AND B~LOEKZ <> 'X'
    INTO TABLE @DATA(LT_PLKO).

  SORT LT_PLKO BY MATNR WERKS.

  SELECT A~MATNR, A~WERKS, A~ART, B~PPLVERW, A~AKTIV
    FROM QMAT AS A INNER JOIN
             TQ30 AS B ON A~ART = B~ART INNER JOIN
             @LT_LIST AS C ON A~MATNR = C~MATNR AND A~WERKS = C~WERKS
    WHERE A~AKTIV = 'X'
        AND B~PPLVERW = '5'
    INTO TABLE @DATA(LT_TQ30).

  SORT LT_TQ30 BY MATNR WERKS.

  LOOP AT GT_LIST INTO GS_LIST.
    READ TABLE LT_MSTA TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_QM = '@01@'.
    ENDIF.

    READ TABLE LT_MARD TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_QS = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '01A' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_01A = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '01C' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_01C = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '05A' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_05A = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '05C' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_05C = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '04E' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_04E = '@01@'.
    ENDIF.

    READ TABLE LT_QMAT TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS ART = '04F' BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      GS_LIST-ICON_04F = '@01@'.
    ENDIF.


    READ TABLE LT_TQ30 TRANSPORTING NO FIELDS WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS BINARY SEARCH.
    IF SY-SUBRC IS INITIAL.
      READ TABLE LT_PLKO INTO DATA(LS_PLKO) WITH KEY MATNR = GS_LIST-MATNR WERKS = GS_LIST-WERKS BINARY SEARCH.
      IF SY-SUBRC IS INITIAL.
        GS_LIST-PLNNR = LS_PLKO-PLNNR.
      ELSE.
        LS_CELLTAB-FNAME = 'PLNNR'.
        LS_CELLTAB-COLOR-COL = 6.
        LS_CELLTAB-COLOR-INT = 0.
        LS_CELLTAB-COLOR-INV = 0.
        APPEND LS_CELLTAB TO GS_LIST-CELLTAB.
      ENDIF.
    ENDIF.


    MODIFY GT_LIST FROM GS_LIST.
  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_GRID
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM SET_GRID .
  CREATE OBJECT GR_DOC
    EXPORTING
*     PARENT                      =
      REPID                       = SY-REPID
      DYNNR                       = SY-DYNNR
*     SIDE                        = DOCK_AT_LEFT
      EXTENSION                   = 999999
*     STYLE                       =
*     LIFETIME                    = lifetime_default
*     CAPTION                     =
*     METRIC                      = 0
*     RATIO                       =
*     NO_AUTODEF_PROGID_DYNNR     =
*     NAME                        =
    EXCEPTIONS
      CNTL_ERROR                  = 1
      CNTL_SYSTEM_ERROR           = 2
      CREATE_ERROR                = 3
      LIFETIME_ERROR              = 4
      LIFETIME_DYNPRO_DYNPRO_LINK = 5
      OTHERS                      = 6.

  CREATE OBJECT GR_DYNDOC
    EXPORTING
      STYLE = 'ALV_GRID'
*     BACKGROUND_COLOR =
*     BDS_STYLESHEET =
*     NO_MARGINS =
    .
  CREATE OBJECT GR_SPLIT
    EXPORTING
      PARENT  = GR_DOC
      ROWS    = 2
      COLUMNS = 1.

  CALL METHOD GR_SPLIT->GET_CONTAINER
    EXPORTING
      ROW       = 1
      COLUMN    = 1
    RECEIVING
      CONTAINER = GR_TOP.

  CALL METHOD GR_SPLIT->GET_CONTAINER
    EXPORTING
      ROW       = 2
      COLUMN    = 1
    RECEIVING
      CONTAINER = GR_BOTTOM.


  CALL METHOD GR_SPLIT->SET_ROW_HEIGHT
    EXPORTING
      ID     = 1
      HEIGHT = 8.

  CREATE OBJECT GR_ALV
    EXPORTING
*     I_SHELLSTYLE      = 0
*     I_LIFETIME        =
      I_PARENT          = GR_BOTTOM
*     I_APPL_EVENTS     = SPACE
*     I_PARENTDBG       =
*     I_APPLOGPARENT    =
*     I_GRAPHICSPARENT  =
*     I_NAME            =
*     I_FCAT_COMPLETE   = SPACE
*     O_PREVIOUS_SRAL_HANDLER =
    EXCEPTIONS
      ERROR_CNTL_CREATE = 1
      ERROR_CNTL_INIT   = 2
      ERROR_CNTL_LINK   = 3
      ERROR_DP_CREATE   = 4
      OTHERS            = 5.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_FIELDCATALOG
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM SET_FIELDCATALOG .
  CALL FUNCTION 'REUSE_ALV_FIELDCATALOG_MERGE'
    EXPORTING
      I_PROGRAM_NAME     = SY-REPID
      I_INTERNAL_TABNAME = 'GT_LIST'
*     I_STRUCTURE_NAME   =
*     I_CLIENT_NEVER_DISPLAY       = 'X'
      I_INCLNAME         = SY-REPID
*     I_BYPASSING_BUFFER =
*     I_BUFFER_ACTIVE    =
    CHANGING
      CT_FIELDCAT        = GT_FCAT_OLD[].

  CALL FUNCTION 'LVC_TRANSFER_FROM_SLIS'
    EXPORTING
      IT_FIELDCAT_ALV = GT_FCAT_OLD[]
*     IT_SORT_ALV     =
*     IT_FILTER_ALV   =
*     IS_LAYOUT_ALV   =
    IMPORTING
      ET_FIELDCAT_LVC = GT_FCAT
*     ET_SORT_LVC     =
*     ET_FILTER_LVC   =
*     ES_LAYOUT_LVC   =
    TABLES
      IT_DATA         = GT_LIST.

  LOOP AT GT_FCAT INTO GS_FCAT.
    CASE GS_FCAT-FIELDNAME.
      WHEN 'NAME1'.
        GS_FCAT-COLTEXT = '플랜트내역'.

      WHEN 'MTBEZ'.
        GS_FCAT-COLTEXT = '자재유형 내역'.

      WHEN 'MMSTA'.
        GS_FCAT-COLTEXT = '자재상태'.

      WHEN 'MTSTB'.
        GS_FCAT-COLTEXT = '자재상태내역'.

      WHEN 'XCHPF'.
        GS_FCAT-COLTEXT = '배치관리'.

      WHEN 'ICON_QM'.
        GS_FCAT-COLTEXT = 'QM뷰'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_QS'.
        GS_FCAT-COLTEXT = '품질재고'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_01A'.
        GS_FCAT-COLTEXT = '01A'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_01C'.
        GS_FCAT-COLTEXT = '01C'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_05A'.
        GS_FCAT-COLTEXT = '05A'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_05C'.
        GS_FCAT-COLTEXT = '05C'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_04E'.
        GS_FCAT-COLTEXT = '04E'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'ICON_04F'.
        GS_FCAT-COLTEXT = '04F'.
        GS_FCAT-EMPHASIZE = 'C300'.
        GS_FCAT-KEY = ' '.

      WHEN 'PLNNR'.
        GS_FCAT-COLTEXT = 'TL입고_5'.
        GS_FCAT-KEY = ' '.
        GS_FCAT-HOTSPOT = 'X'.

    ENDCASE.
    MODIFY GT_FCAT FROM GS_FCAT.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_LAYOUT
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM SET_LAYOUT .
  IF GS_LAYO IS INITIAL.
    DATA: LV_TEXT TYPE CHAR30.
*    LV_TEXT = '자재생성일: ' && S_ERSDA-LOW && ` ~ `&& S_ERSDA-HIGH && cl_abap_char_utilities=>newline && 'test'.
*    CL_ABAP_CHAR_UTILITIES=>NEWLINE .
*    GS_LAYO-GRID_TITLE = |월별 근무일 현황{ CL_ABAP_CHAR_UTILITIES=>CR_LF }2025년 9월 기준|.
    GS_LAYO-ZEBRA = 'X'.
    GS_LAYO-CWIDTH_OPT = 'X'.
    GS_LAYO-SEL_MODE = 'A'. "A, B, C, D
*    GS_LAYO-EXCP_FNAME = 'LIGHT'.
*    GS_LAYO-EXCP_LED = 'X'.
*    GS_LAYO-INFO_FNAME = 'COLOR'  . " row
    GS_LAYO-CTAB_FNAME = 'CELLTAB'. " cell
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_HANDLER
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM SET_HANDLER .

  CREATE OBJECT G_EVENT_RECEIVER01.
  SET HANDLER: G_EVENT_RECEIVER01->ON_HOTSPOT FOR GR_ALV ACTIVATION 'X',
                      G_EVENT_RECEIVER01->HANDLE_TOP_OF_PAGE FOR GR_ALV.


  "TOP OF PAGE
  CALL METHOD GR_DYNDOC->INITIALIZE_DOCUMENT
    EXPORTING
      BACKGROUND_COLOR = CL_DD_AREA=>COL_TEXTAREA.

  CALL METHOD GR_DYNDOC->DISPLAY_DOCUMENT
    EXPORTING
      PARENT             = GR_TOP
    EXCEPTIONS
      HTML_DISPLAY_ERROR = 1.


  CALL METHOD GR_ALV->LIST_PROCESSING_EVENTS
    EXPORTING
      I_EVENT_NAME = 'TOP_OF_PAGE'
      I_DYNDOC_ID  = GR_DYNDOC.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form DISPLAY_ALV
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM DISPLAY_ALV .

  GS_VARIANT-REPORT = SY-CPROG.
  GS_VARIANT-VARIANT = P_VAR.

  CALL METHOD GR_ALV->SET_TABLE_FOR_FIRST_DISPLAY
    EXPORTING
*     I_BUFFER_ACTIVE               =
*     I_BYPASSING_BUFFER            =
*     I_CONSISTENCY_CHECK           =
*     I_STRUCTURE_NAME              =
      IS_VARIANT                    = GS_VARIANT
      I_SAVE                        = 'A'
*     I_DEFAULT                     = 'X'
      IS_LAYOUT                     = GS_LAYO
*     IS_PRINT                      =
*     IT_SPECIAL_GROUPS             =
*     IT_TOOLBAR_EXCLUDING          =
*     IT_HYPERLINK                  =
*     IT_ALV_GRAPHICS               =
*     IT_EXCEPT_QINFO               =
*     IR_SALV_ADAPTER               =
    CHANGING
      IT_OUTTAB                     = GT_LIST[]
      IT_FIELDCATALOG               = GT_FCAT
*     IT_SORT                       =
*     IT_FILTER                     =
    EXCEPTIONS
      INVALID_PARAMETER_COMBINATION = 1
      PROGRAM_ERROR                 = 2
      TOO_MANY_LINES                = 3
      OTHERS                        = 4.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form HOTSPOT_CLICK
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_COLUMN_ID
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM HOTSPOT_CLICK USING    P_COLUMN_ID
                             PS_ROW_NO TYPE LVC_S_ROID.

  READ TABLE GT_LIST INDEX PS_ROW_NO-ROW_ID INTO GS_LIST.

  CASE P_COLUMN_ID.
    WHEN 'PLNNR'.


      SELECT *
     FROM MAPL AS A INNER JOIN PLKO AS B
     ON A~PLNTY = B~PLNTY
     AND A~PLNNR = B~PLNNR
     INTO TABLE @DATA(LT_MAPL)
     WHERE A~MATNR = @GS_LIST-MATNR
         AND A~WERKS = @GS_LIST-WERKS
         AND B~VERWE = '5'
         AND B~PLNNR = @GS_LIST-PLNNR
         AND B~DELKZ <> 'X'
         AND B~LOEKZ <> 'X'.

      IF LT_MAPL IS NOT INITIAL.
        SET PARAMETER ID 'MAT' FIELD GS_LIST-MATNR.
        SET PARAMETER ID 'WRK' FIELD GS_LIST-WERKS.
        SET PARAMETER ID 'PLN' FIELD GS_LIST-PLNNR.

        CALL TRANSACTION 'QP02' AND SKIP FIRST SCREEN.
      ELSE.
        MESSAGE S009 DISPLAY LIKE 'E'. "검사계획이 존재하지 않습니다..
      ENDIF.
  ENDCASE.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form handle_top_of_page
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_DYNDOC_ID
*&---------------------------------------------------------------------*
FORM HANDLE_TOP_OF_PAGE  USING    P_DYNDOC_ID TYPE REF TO CL_DD_DOCUMENT.

  DATA : L_TEXT1(255) TYPE C,
         L_TEXT2(255) TYPE C,
         L_TEXT3(255) TYPE C,
         L_TEXT4(255) TYPE C.

*  DATA: r_qtable TYPE REF TO cl_dd_table_area.  "quick table

  DATA : LV_TEXT   TYPE SDYDO_TEXT_ELEMENT.
*  DATA : ls_title  LIKE gt_title.

  DATA: IDX_01   TYPE I,
        LO_TABLE TYPE REF TO CL_DD_TABLE_ELEMENT,
        LO_KEY   TYPE REF TO CL_DD_AREA,
        LO_INFO  TYPE REF TO CL_DD_AREA.

  P_DYNDOC_ID->INITIALIZE_DOCUMENT( ).
*1. 자재 생성일
  IF IDX_01 IS INITIAL.
    CALL METHOD P_DYNDOC_ID->ADD_TABLE
      EXPORTING
        NO_OF_COLUMNS = 2
        WITH_HEADING  = ''
        BORDER        = '0'
        WIDTH         = '400'
      IMPORTING
        TABLE         = LO_TABLE.
    CALL METHOD LO_TABLE->ADD_COLUMN
      IMPORTING
        COLUMN = LO_KEY.
    CALL METHOD LO_TABLE->ADD_COLUMN
      IMPORTING
        COLUMN = LO_INFO.
    IDX_01 = 1.
  ENDIF.

  CONCATENATE `자재 생성일 : ` S_ERSDA-LOW+0(4) '.' S_ERSDA-LOW+4(2) '.' S_ERSDA-LOW+6(2) ` ~ `
                                            S_ERSDA-HIGH+0(4) '.' S_ERSDA-HIGH+4(2) '.' S_ERSDA-HIGH+6(2) INTO LV_TEXT.
*  lv_text = ls_title-key.
  LO_KEY->ADD_TEXT( TEXT = LV_TEXT
*                    sap_emphasis = cl_dd_area=>strong
                    SAP_FONTSIZE = CL_DD_DOCUMENT=>MEDIUM ).
  LO_KEY->NEW_LINE( ).

** line 2
  CONCATENATE '플랜트    :' S_WERKS-LOW INTO L_TEXT2 SEPARATED BY SPACE.
  LO_KEY->ADD_GAP( WIDTH = 6 ).
  LO_KEY->ADD_TEXT( TEXT         = L_TEXT2
*                     sap_emphasis = cl_dd_area=>strong
                     SAP_FONTSIZE = CL_DD_DOCUMENT=>MEDIUM ).
  LO_KEY->NEW_LINE( ).
* line 3
  IF S_MATNR-LOW IS NOT INITIAL.
    CONCATENATE '자재     :' S_MATNR-LOW INTO L_TEXT4 SEPARATED BY SPACE.
    LO_KEY->ADD_GAP( WIDTH = 9 ).
    LO_KEY->ADD_TEXT( TEXT         = L_TEXT4
*                     sap_emphasis = cl_dd_area=>strong
                       SAP_FONTSIZE = CL_DD_DOCUMENT=>MEDIUM ).
    LO_KEY->NEW_LINE( ).
  ENDIF.

*  CALL METHOD p_id->add_icon
*    EXPORTING
*      sap_icon = 'ICON_GREEN_LIGHT'.

* merge documents
  P_DYNDOC_ID->MERGE_DOCUMENT( ).
* display documents
  CALL METHOD P_DYNDOC_ID->DISPLAY_DOCUMENT
    EXPORTING
      REUSE_CONTROL      = 'X'
      REUSE_REGISTRATION = 'X'
    EXCEPTIONS
      HTML_DISPLAY_ERROR = 1.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form REFRESH_ALV_LIST
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM REFRESH_ALV_LIST .
  DATA: LS_STBL TYPE LVC_S_STBL.

  LS_STBL-ROW = 'X'.
  LS_STBL-COL = 'X'.
  CALL METHOD GR_ALV->REFRESH_TABLE_DISPLAY
    EXPORTING
      IS_STABLE = LS_STBL.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form QM_VIEW_CHANGE
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM QM_VIEW_CHANGE .
  DATA: LT_ROW   TYPE LVC_T_ROW,
        LS_ROW   LIKE LINE OF LT_ROW,
        LT_LIST  LIKE TABLE OF GT_LIST,
        LS_LIST  LIKE GS_LIST,
        LV_COUNT TYPE I.
  CLEAR: LT_LIST[], LT_LIST, LS_LIST.

  CALL METHOD GR_ALV->GET_SELECTED_ROWS
    IMPORTING
      ET_INDEX_ROWS = LT_ROW.

  DESCRIBE TABLE LT_ROW  LINES LV_COUNT.

  IF LV_COUNT IS INITIAL.
    MESSAGE S001 DISPLAY LIKE 'E'. "선택된 데이터가 없습니다.
    RETURN.
  ELSEIF LV_COUNT > 1.
    MESSAGE S002 DISPLAY LIKE 'E' WITH LV_COUNT. "& 건의 데이터가 선택되었습니다.
    RETURN.
  ENDIF.

  READ TABLE LT_ROW INTO LS_ROW INDEX 1.

  READ TABLE GT_LIST INTO GS_LIST INDEX LS_ROW-INDEX.

  SET PARAMETER ID 'MAT' FIELD GS_LIST-MATNR.
  SET PARAMETER ID 'WRK' FIELD GS_LIST-WERKS.
  SET PARAMETER ID 'MXX' FIELD 'Q'.

  CALL TRANSACTION 'MM02' AND SKIP FIRST SCREEN.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form INSPECTION_PLAN_CREATE
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM INSPECTION_PLAN_CREATE .
  DATA: LT_ROW   TYPE LVC_T_ROW,
        LS_ROW   LIKE LINE OF LT_ROW,
        LT_LIST  LIKE TABLE OF GT_LIST,
        LS_LIST  LIKE GS_LIST,
        LV_COUNT TYPE I.
  CLEAR: LT_LIST[], LT_LIST, LS_LIST.

  CALL METHOD GR_ALV->GET_SELECTED_ROWS
    IMPORTING
      ET_INDEX_ROWS = LT_ROW.

  DESCRIBE TABLE LT_ROW  LINES LV_COUNT.

  IF LV_COUNT IS INITIAL.
    MESSAGE S001 DISPLAY LIKE 'E'. "선택된 데이터가 없습니다.
    RETURN.
  ELSEIF LV_COUNT > 1.
    MESSAGE S002 DISPLAY LIKE 'E' WITH LV_COUNT. "& 건의 데이터가 선택되었습니다.
    RETURN.
  ENDIF.

  READ TABLE LT_ROW INTO LS_ROW INDEX 1.

  READ TABLE GT_LIST INTO GS_LIST INDEX LS_ROW-INDEX.


  SET PARAMETER ID 'MAT' FIELD GS_LIST-MATNR.
  SET PARAMETER ID 'WRK' FIELD GS_LIST-WERKS.
  SET PARAMETER ID 'PLN' FIELD ' '.

  CALL TRANSACTION 'QP01' AND SKIP FIRST SCREEN.
ENDFORM.
