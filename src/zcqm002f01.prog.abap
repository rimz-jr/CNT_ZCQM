*&---------------------------------------------------------------------*
*& Include          ZCQM001F01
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
  SSCRFIELDS-FUNCTXT_01 = ICON_EXPORT && '검사계획 양식'.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form AT_SELECTION_SCREEN
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM AT_SELECTION_SCREEN .
*  DATA : LV_FORM    LIKE WWWDATATAB-OBJID,
*         LS_WWWDATA LIKE WWWDATATAB.
*  DATA : LV_DOCUMENT TYPE  STRING,
*         LV_FNAME    LIKE RLGRAP-FILENAME.

  IF SSCRFIELDS-UCOMM = 'FC01'.

    PERFORM TEMPLATE_DOWNLOAD.

  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form START_OF_SELECTION
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM START_OF_SELECTION .
  DATA: LT_UPLOAD LIKE GT_UPLOAD[].
  DATA: LV_MSG TYPE STRING.

  IF P_FNAME IS INITIAL.
    MESSAGE S010 DISPLAY LIKE 'E'."선택한 파일이 없습니다.
    GV_SUBRC = 4.
    EXIT.
  ENDIF.

  CALL FUNCTION 'ALSM_EXCEL_TO_INTERNAL_TABLE'
    EXPORTING
      FILENAME                = P_FNAME
      I_BEGIN_COL             = 1
      I_BEGIN_ROW             = 3
      I_END_COL               = 256
      I_END_ROW               = 65535
    TABLES
      INTERN                  = GT_EXCEL
    EXCEPTIONS
      INCONSISTENT_PARAMETERS = 1
      UPLOAD_OLE              = 2
      OTHERS                  = 3.
  IF SY-SUBRC IS NOT INITIAL.
    MESSAGE S011 DISPLAY LIKE 'E'. "업로드 오류
    GV_SUBRC = 4.
    EXIT.
  ENDIF.

  IF GT_EXCEL IS INITIAL.
    MESSAGE S003 DISPLAY LIKE 'E'. "데이터가 없습니다.
    GV_SUBRC = 4.
    EXIT.
  ENDIF.

  "ALV LIST
  LOOP AT GT_EXCEL ASSIGNING FIELD-SYMBOL(<FS_EXCEL>).
    ASSIGN COMPONENT <FS_EXCEL>-COL OF STRUCTURE GS_UPLOAD TO FIELD-SYMBOL(<FS>).

    IF SY-SUBRC = 0.
      IF <FS_EXCEL>-COL = 3. "주요일자 . - / 제거
        REPLACE ALL OCCURRENCES OF '.' IN <FS_EXCEL>-VALUE WITH ''.
        REPLACE ALL OCCURRENCES OF '-' IN <FS_EXCEL>-VALUE WITH ''.
        REPLACE ALL OCCURRENCES OF '/' IN <FS_EXCEL>-VALUE WITH ''.
        CONDENSE <FS_EXCEL>-VALUE NO-GAPS.
      ENDIF.

*      IF <FS_EXCEL>-COL = 21. "소수점자리 정규식
*        DATA: LV_PATTERN(20),
*              LR_MATCHER     TYPE REF TO CL_ABAP_MATCHER,
*              LV_SUCCESS.
*
*        LV_PATTERN = '[0-9]+$'.
*        LR_MATCHER = CL_ABAP_MATCHER=>CREATE( PATTERN = LV_PATTERN
*                                                                    TEXT = <FS_EXCEL>-VALUE ).
*
*        LV_SUCCESS = LR_MATCHER->MATCH( ).
*
*      ENDIF.



      IF <FS_EXCEL>-COL >= 23 AND <FS_EXCEL>-COL <= 25. "목표 상한 하한 , 제거
        REPLACE ALL OCCURRENCES OF ',' IN <FS_EXCEL>-VALUE WITH ''.
        CONDENSE <FS_EXCEL>-VALUE NO-GAPS.
      ENDIF.

      TRY.
          <FS> = <FS_EXCEL>-VALUE.
        CATCH CX_SY_CONVERSION_NO_NUMBER INTO DATA(OP_REF).
*          LV_MSG = OP_REF->GET_TEXT( ).
          MESSAGE S004 DISPLAY LIKE 'E' WITH <FS_EXCEL>-VALUE '의 양식유형이 맞지않습니다'. "업로드 오류
          GV_SUBRC = 4.
      ENDTRY.

    ENDIF.
    AT END OF ROW.
      APPEND GS_UPLOAD TO GT_UPLOAD.
      CLEAR GS_UPLOAD.
    ENDAT.
  ENDLOOP.
  MOVE-CORRESPONDING GT_UPLOAD[] TO GT_LIST[].

  "플랜트 유효성검사용
  SELECT *
    FROM T001W
    INTO TABLE @DATA(LT_T001W).

  "유효성검사
  LOOP AT GT_LIST INTO GS_LIST.
    GS_LIST-STATUS_ICON = ICON_LED_YELLOW.
    PERFORM CHECK_VALIDATION TABLES LT_T001W CHANGING GS_LIST.

    MODIFY GT_LIST FROM GS_LIST.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form VALUE_REQUEST_P_FNAME
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM VALUE_REQUEST_P_FNAME .
  CALL FUNCTION 'F4_FILENAME'
    IMPORTING
      FILE_NAME = P_FNAME.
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

  CREATE OBJECT GR_ALV
    EXPORTING
*     I_SHELLSTYLE      = 0
*     I_LIFETIME        =
      I_PARENT          = GR_DOC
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

  CREATE OBJECT G_EVENT_RECEIVER01.
  SET HANDLER: G_EVENT_RECEIVER01->ON_HOTSPOT FOR GR_ALV ACTIVATION 'X',
                      G_EVENT_RECEIVER01->DATA_CHANGED FOR GR_ALV,
                      G_EVENT_RECEIVER01->HANDLE_TOOLBAR FOR GR_ALV,
                      G_EVENT_RECEIVER01->HANDLE_USER_COMMAND FOR GR_ALV..

  CALL METHOD GR_ALV->REGISTER_EDIT_EVENT
    EXPORTING
      I_EVENT_ID = CL_GUI_ALV_GRID=>MC_EVT_MODIFIED.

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
  CALL METHOD GR_ALV->SET_TABLE_FOR_FIRST_DISPLAY
    EXPORTING
*     I_BUFFER_ACTIVE               =
*     I_BYPASSING_BUFFER            =
*     I_CONSISTENCY_CHECK           =
*     I_STRUCTURE_NAME              =
*     IS_VARIANT                    =
*     I_SAVE                        =
*     I_DEFAULT                     = 'X'
      IS_LAYOUT                     = GS_LAYO
*     IS_PRINT                      =
*     IT_SPECIAL_GROUPS             =
      IT_TOOLBAR_EXCLUDING          = GT_EXCLUDE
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
      WHEN 'MARK'.
        GS_FCAT-COLTEXT = '선택'.
        GS_FCAT-CHECKBOX = 'X'.
        GS_FCAT-EDIT = 'X'.

      WHEN 'STATUS_ICON'.
        GS_FCAT-COLTEXT = '상태'.

      WHEN 'MESSAGE'.
        GS_FCAT-COLTEXT = '결과메시지'.

        "초기화면
      WHEN 'MATNR'.
        GS_FCAT-HOTSPOT = 'X'.
      WHEN 'WERKS'.
        GS_FCAT-HOTSPOT = 'X'.
      WHEN 'STTAG'.
        GS_FCAT-HOTSPOT = 'X'.
        "헤더 세부사항
      WHEN 'VERWE'.
      WHEN 'STATU'.
      WHEN 'PLNME'.
      WHEN 'SLWBEZ'.
      WHEN 'QDYNHEAD'.
      WHEN 'QDYNREGEL'.
        "작업개요
      WHEN 'VORNR'.
      WHEN 'STEUS'.
      WHEN 'LTXA1'.
        "특성 개요
      WHEN 'MERKNR'.
      WHEN 'VERWMERKM'.
      WHEN 'PLMKB'.
      WHEN 'MKVERSION'.
      WHEN 'KURZTEXT'.
      WHEN 'PMTNR'.
      WHEN 'KAWERK'.
      WHEN 'PMVERSION'.
      WHEN 'STICHPRVER'.
      WHEN 'STELLEN'.
      WHEN 'MASSEINHSW'.
        GS_FCAT-REF_FIELD = ' '.
        GS_FCAT-REF_TABLE = ' '.
      WHEN 'SOLLWERT'.
      WHEN 'TOLERANZUN'.
      WHEN 'TOLERANZOB'.
      WHEN 'AUSWMENGE1'.
      WHEN 'AUSWMGWRK1'.
      WHEN 'DUMMY10'.
      WHEN 'DUMMY20'.
      WHEN 'DUMMY40'.

    ENDCASE.

    MODIFY GT_FCAT FROM GS_FCAT.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form TEMPLATE_DOWNLOAD
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM TEMPLATE_DOWNLOAD .
  DATA: LV_SAVEPATH TYPE STRING,
        LV_OBJID    TYPE W3OBJID.

  "저장위치 선택
  PERFORM SET_SAVE_PATH CHANGING LV_SAVEPATH.

  "Web Repository에서 파일 선택 및 저장
  PERFORM SAVE_TEMPLATE USING LV_SAVEPATH 'Z_QM002_QP01'.
ENDFORM.
FORM SET_SAVE_PATH CHANGING PV_SAVEPATH.
  DATA : LV_PATH          TYPE STRING,
         LV_SAVE_FILENAME TYPE STRING.
  DATA(LV_FILENAME) = |검사계획 양식| & |.xls|.

  CL_GUI_FRONTEND_SERVICES=>FILE_SAVE_DIALOG(
    EXPORTING
      DEFAULT_FILE_NAME         = LV_FILENAME
      FILE_FILTER               = 'Excel files (*.XLS;*.XLSX)|*.XLSX'
      INITIAL_DIRECTORY         = LV_PATH"'D:\'
    CHANGING
      FILENAME                  = LV_SAVE_FILENAME
      PATH                      = LV_PATH
      FULLPATH                  = PV_SAVEPATH
    EXCEPTIONS
      CNTL_ERROR                = 1                " Control error
      ERROR_NO_GUI              = 2                " No GUI available
      NOT_SUPPORTED_BY_GUI      = 3                " GUI does not support this
      INVALID_DEFAULT_FILE_NAME = 4                " Invalid default file name
      OTHERS                    = 5
  ).
  IF SY-SUBRC <> 0.
    MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
  ENDIF.
ENDFORM.
FORM SAVE_TEMPLATE USING PV_SAVEPATH LV_OBJID.

  DATA : LS_WWWDATA TYPE WWWDATATAB,
         LV_FILE    TYPE RLGRAP-FILENAME.

  SELECT SINGLE * INTO CORRESPONDING FIELDS OF LS_WWWDATA
    FROM WWWDATA
    WHERE OBJID = LV_OBJID.  "저장한 파일명

  CHECK PV_SAVEPATH IS NOT INITIAL.
  LV_FILE = PV_SAVEPATH.

  " 다운로드
  CALL FUNCTION 'DOWNLOAD_WEB_OBJECT'
    EXPORTING
      KEY         = LS_WWWDATA
      DESTINATION = LV_FILE.

  "파일 열기
  IF SY-SUBRC = 0.
    CL_GUI_FRONTEND_SERVICES=>EXECUTE(
      EXPORTING
        DOCUMENT               = PV_SAVEPATH      " Path+Name to Document
        OPERATION              = 'OPEN'           " Reserved: Verb for ShellExecute
      EXCEPTIONS
        CNTL_ERROR             = 1       " Control error
        ERROR_NO_GUI           = 2       " No GUI available
        BAD_PARAMETER          = 3       " Incorrect parameter combination
        FILE_NOT_FOUND         = 4       " File not found
        PATH_NOT_FOUND         = 5       " Path not found
        FILE_EXTENSION_UNKNOWN = 6       " Could not find application for specified extension
        ERROR_EXECUTE_FAILED   = 7       " Could not execute application or document
        SYNCHRONOUS_FAILED     = 8       " Cannot Call Application Synchronously
        NOT_SUPPORTED_BY_GUI   = 9       " GUI does not support this
        OTHERS                 = 10
    ).
  ENDIF.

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
*    GS_LAYO-GRID_TITLE = 'ALV TEST'.
    GS_LAYO-ZEBRA = 'X'.
    GS_LAYO-CWIDTH_OPT = 'X'.
    GS_LAYO-SEL_MODE = 'A'. "A, B, C, D
*    GS_LAYO-BOX_FNAME = 'MARK'.
*    GS_LAYO-EXCP_FNAME = 'LIGHT'.
*    GS_LAYO-EXCP_LED = 'X'.
*    GS_LAYO-INFO_FNAME = 'COLOR'  . " row
    GS_LAYO-CTAB_FNAME = 'CELLTAB'. " cell
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form CHECK_VALIDATION
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_T001W
*&      --> LT_TQ27
*&      --> LT_QPMK
*&      <-- GS_LIST
*&---------------------------------------------------------------------*
FORM CHECK_VALIDATION  TABLES    PT_T001W STRUCTURE T001W
                       CHANGING PS_LIST LIKE GS_LIST.
  DATA: LS_CELLTAB TYPE LVC_S_SCOL.
  CLEAR: LS_CELLTAB.

  IF PS_LIST-MATNR IS INITIAL "자재번호
    OR PS_LIST-WERKS      IS INITIAL  "플랜트
    OR PS_LIST-STTAG  IS INITIAL  "주요일자
    OR PS_LIST-VERWE IS INITIAL "용도
    OR PS_LIST-STATU IS INITIAL. "상태

    PS_LIST-MESSAGE = '필수값이 누락되었습니다.'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

  SORT: PT_T001W.
  IF PS_LIST-MATNR IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        INPUT  = PS_LIST-MATNR
      IMPORTING
        OUTPUT = PS_LIST-MATNR(18).

    SELECT SINGLE MATNR
      FROM MARA
      INTO @DATA(LS_MATNR)
      WHERE MATNR = @PS_LIST-MATNR.

    IF SY-SUBRC IS NOT  INITIAL.
      PS_LIST-MESSAGE = '존재하지 않는 자재입니다.'.
      PS_LIST-STATUS_ICON = ICON_LED_RED.
    ENDIF.
  ENDIF.

  READ TABLE PT_T001W WITH KEY WERKS = PS_LIST-WERKS BINARY SEARCH .
  IF SY-SUBRC IS NOT INITIAL.
    PS_LIST-MESSAGE = '존재하지 않는 플랜트입니다.'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      INPUT  = PS_LIST-MKVERSION
    IMPORTING
      OUTPUT = PS_LIST-MKVERSION.

  "기본값
  SELECT SINGLE A~STELLEN, A~MASSEINHSW, A~SOLLWERT, A~TOLERANZUN, A~TOLERANZOB, A~CODEGRQUAL, A~CODEQUAL, A~DUMMY10, A~DUMMY20, A~DUMMY40,
                        B~KURZTEXT,
                        C~AUSWMGWRK1, C~AUSWMENGE1
    FROM QPMK AS A LEFT OUTER JOIN
            QPMT AS B ON A~ZAEHLER = B~ZAEHLER AND A~MKMNR = B~MKMNR AND A~VERSION = B~VERSION AND B~SPRACHE = @SY-LANGU LEFT OUTER JOIN
            QPMZ AS C ON A~ZAEHLER = C~ZAEHLER AND A~MKMNR = C~MKMNR AND A~VERSION = C~VERSION AND C~KATAB1 = 'X'
    INTO @DATA(LS_QPMK)
    WHERE A~MKMNR = @PS_LIST-VERWMERKM
        AND A~ZAEHLER  = @PS_LIST-PLMKB
        AND A~VERSION = @PS_LIST-MKVERSION.

  IF SY-SUBRC IS INITIAL.
    IF PS_LIST-KURZTEXT IS INITIAL. "특성내역
      PS_LIST-KURZTEXT = LS_QPMK-KURZTEXT.
    ELSE.
      LS_CELLTAB-FNAME = 'KURZTEXT'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-STELLEN IS INITIAL. "수량값의 소수자리수
      PS_LIST-STELLEN = LS_QPMK-STELLEN.
    ELSE.
      LS_CELLTAB-FNAME = 'STELLEN'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-MASSEINHSW IS INITIAL. "수량값의 관리 단위
      PS_LIST-MASSEINHSW = LS_QPMK-MASSEINHSW.
    ELSE.
      LS_CELLTAB-FNAME = 'MASSEINHSW'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-SOLLWERT IS INITIAL. "목표값
      CALL FUNCTION 'FLTP_CHAR_CONVERSION'
        EXPORTING
          DECIM = PS_LIST-STELLEN
*         EXPON = 0
          INPUT = LS_QPMK-SOLLWERT
*         IVALU = ' '
*         MASKN = ' '
        IMPORTING
          FLSTR = PS_LIST-SOLLWERT.
*      PS_LIST-SOLLWERT = LS_QPMK-SOLLWERT.
    ELSE.
      LS_CELLTAB-FNAME = 'SOLLWERT'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-TOLERANZUN IS INITIAL. "하한선값
      CALL FUNCTION 'FLTP_CHAR_CONVERSION'
        EXPORTING
          DECIM = PS_LIST-STELLEN
*         EXPON = 0
          INPUT = LS_QPMK-TOLERANZUN
*         IVALU = ' '
*         MASKN = ' '
        IMPORTING
          FLSTR = PS_LIST-TOLERANZUN.
*      PS_LIST-TOLERANZUN = LS_QPMK-TOLERANZUN.
    ELSE.
      LS_CELLTAB-FNAME = 'TOLERANZUN'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-TOLERANZOB IS INITIAL. "상한선값
      CALL FUNCTION 'FLTP_CHAR_CONVERSION'
        EXPORTING
          DECIM = PS_LIST-STELLEN
*         EXPON = 0
          INPUT = LS_QPMK-TOLERANZOB
*         IVALU = ' '
*         MASKN = ' '
        IMPORTING
          FLSTR = PS_LIST-TOLERANZOB.
*      PS_LIST-TOLERANZOB = LS_QPMK-TOLERANZOB.
    ELSE.
      LS_CELLTAB-FNAME = 'TOLERANZOB'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-AUSWMENGE1 IS INITIAL. "선택세트
      PS_LIST-AUSWMENGE1 = LS_QPMK-AUSWMENGE1.
    ELSE.
      LS_CELLTAB-FNAME = 'AUSWMENGE1'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-AUSWMGWRK1 IS INITIAL. "선택세트 플랜트
      PS_LIST-AUSWMGWRK1 = LS_QPMK-AUSWMGWRK1.
    ELSE.
      LS_CELLTAB-FNAME = 'AUSWMGWRK1'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-DUMMY10 IS INITIAL. "DUMMY10
      PS_LIST-DUMMY10 = LS_QPMK-DUMMY10.
    ELSE.
      LS_CELLTAB-FNAME = 'DUMMY10'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-DUMMY20 IS INITIAL. "DUMMY20
      PS_LIST-DUMMY20 = LS_QPMK-DUMMY20.
    ELSE.
      LS_CELLTAB-FNAME = 'DUMMY20'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.

    IF PS_LIST-DUMMY40 IS INITIAL. "DUMMY40
      PS_LIST-DUMMY40 = LS_QPMK-DUMMY40.
    ELSE.
      LS_CELLTAB-FNAME = 'DUMMY40'.
      LS_CELLTAB-COLOR-COL = 3.
      LS_CELLTAB-COLOR-INT = 0.
      LS_CELLTAB-COLOR-INV = 0.
      APPEND LS_CELLTAB TO PS_LIST-CELLTAB.
    ENDIF.
  ENDIF.

  "단위
  SELECT SINGLE MSEH6
    FROM T006A
    INTO @PS_LIST-MASSEINHSW
    WHERE SPRAS = @SY-LANGU
        AND MSEHI = @PS_LIST-MASSEINHSW.


  "검사계획 조회
  SELECT *
    FROM MAPL AS A INNER JOIN PLKO AS B
    ON A~PLNTY = B~PLNTY
    AND A~PLNNR = B~PLNNR
    INTO TABLE @DATA(LT_MAPL)
    WHERE A~MATNR = @PS_LIST-MATNR
        AND A~WERKS = @PS_LIST-WERKS
        AND B~VERWE = @PS_LIST-VERWE
        AND B~STATU = @PS_LIST-STATU
        AND B~DELKZ <> 'X'
        AND B~LOEKZ <> 'X'.

  IF SY-SUBRC IS INITIAL.
    PS_LIST-MESSAGE = '기존 유효한 검사 계획이 존재합니다'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form CHECK_ERROR
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GT_LIST
*&---------------------------------------------------------------------*
FORM CHECK_ERROR  TABLES   PT_LIST STRUCTURE GT_LIST.
  DATA: LT_LIST LIKE TABLE OF GT_LIST.

  MOVE-CORRESPONDING PT_LIST[] TO LT_LIST[].
  SORT LT_LIST.
  READ TABLE LT_LIST WITH KEY STATUS_ICON = ICON_LED_RED BINARY SEARCH TRANSPORTING NO FIELDS.
  IF SY-SUBRC IS INITIAL.
    MESSAGE S006 DISPLAY LIKE 'E'. "오류가 존재하는 라인이 포함되어 있습니다. 확인 후 다시 실행하세요.
    GV_SUBRC = 4.
  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form BDC_DATA_SET
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM BDC_DATA_SET TABLES   PT_LIST STRUCTURE GT_LIST.
  DATA: LT_LIST    LIKE TABLE OF GS_LIST,
        LV_STELLEN TYPE CHAR3.

  MOVE-CORRESPONDING PT_LIST[] TO LT_LIST.


  SELECT A~MARK, A~MATNR, A~WERKS, A~STTAG, A~VERWE, A~STATU, A~PLNME, A~SLWBEZ, A~QDYNREGEL, A~STEUS, A~LTXA1
    FROM @LT_LIST AS A
    WHERE MARK = 'X'
    INTO TABLE @DATA(LT_LIST_H).

  SORT: LT_LIST_H, LT_LIST.

  DELETE ADJACENT DUPLICATES FROM LT_LIST_H COMPARING MATNR WERKS STTAG.

  "HEADER
  LOOP AT LT_LIST_H INTO DATA(LS_LIST_H) WHERE MARK = 'X'.
    CLEAR: GT_BDCDATA, GT_MESSAGE, GS_MESSAGE.

    PERFORM BDCDATA_SCREEN USING 'X' 'SAPLCPDI' '8010'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=XALU',
                                                   'RC27M-MATNR' LS_LIST_H-MATNR,
                                                   'RC27M-WERKS' LS_LIST_H-WERKS,
                                                   'RC271-PLNNR' ' ',
                                                   'RC271-STTAG' LS_LIST_H-STTAG.

    PERFORM BDCDATA_SCREEN USING 'X' 'SAPLCPDA' '1200'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=VOUE',
                                                   'PLKOD-VERWE' LS_LIST_H-VERWE,
                                                   'PLKOD-STATU' LS_LIST_H-STATU,
                                                   'PLKOD-SLWBEZ' LS_LIST_H-SLWBEZ.
    IF LS_LIST_H-PLNME IS NOT INITIAL.
      PERFORM BDCDATA_VALUE USING: 'PLKOD-PLNME' LS_LIST_H-PLNME.
    ENDIF.

    IF LS_LIST_H-QDYNREGEL IS NOT INITIAL.
      PERFORM BDCDATA_VALUE USING: 'PLKOD-QDYNHEAD' '1',
                                                     'PLKOD-QDYNREGEL' LS_LIST_H-QDYNREGEL.
    ENDIF.

    "작업
    PERFORM BDCDATA_SCREEN USING 'X' 'SAPLCPDI' '1400'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QMUE',
                                                   'PLPOD-STEUS(01)' LS_LIST_H-STEUS.
    IF LS_LIST_H-LTXA1 IS NOT INITIAL.
      PERFORM BDCDATA_VALUE USING:'PLPOD-LTXA1(01)' LS_LIST_H-LTXA1.
    ENDIF.

    PERFORM BDCDATA_VALUE USING : 'RC27X-FLG_SEL(01)' 'X'.

    "검사특징
    LOOP AT LT_LIST INTO DATA(LS_LIST) WHERE MATNR = LS_LIST_H-MATNR
                                                            AND WERKS = LS_LIST_H-WERKS
                                                            AND STTAG = LS_LIST_H-STTAG
                                                            AND MARK = 'X'.


      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '0150'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QMEF'. "라인 추가

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '0150'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '/00',
                                                     'PLMKB-MERKNR(01)' LS_LIST-MERKNR,
                                                     'PLMKB-VERWMERKM(01)' LS_LIST-VERWMERKM,
                                                     'PLMKB-QPMK_WERKS(01)' LS_LIST-WERKS,
                                                     'PLMKB-MKVERSION(01)' LS_LIST-MKVERSION.
      IF LS_LIST-KURZTEXT IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING:  'PLMKB-KURZTEXT(01)' LS_LIST-KURZTEXT.

      ENDIF.


      "검사방법
      IF LS_LIST-PMTNR IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-PMETHODE(01)' LS_LIST-PMTNR.
      ENDIF.
      "검사플랜트
      PERFORM BDCDATA_VALUE USING: 'PLMKB-QMTB_WERKS(01)' LS_LIST-KAWERK.
      "검사버전
      IF LS_LIST-PMVERSION IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-PMTVERSION(01)' LS_LIST-PMVERSION.
      ENDIF.

      "샘플링
      PERFORM BDCDATA_VALUE USING: 'PLMKB-STICHPRVER(01)' LS_LIST-STICHPRVER.

      "소수자리수
      IF LS_LIST-STELLEN IS NOT INITIAL.
        LV_STELLEN = LS_LIST-STELLEN.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-STELLEN(01)' LV_STELLEN.
      ENDIF.
      "목표값
      IF LS_LIST-SOLLWERT IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'QFLTP-SOLLWERT(01)' LS_LIST-SOLLWERT.
      ENDIF.
      "하한선값
      IF LS_LIST-TOLERANZUN IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'QFLTP-TOLERANZUN(01)' LS_LIST-TOLERANZUN.
      ENDIF.
      "상한선값
      IF LS_LIST-TOLERANZOB IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'QFLTP-TOLERANZOB(01)' LS_LIST-TOLERANZOB.
      ENDIF.
      "선택세트
      IF LS_LIST-AUSWMENGE1 IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-AUSWMENGE1(01)' LS_LIST-AUSWMENGE1.
      ENDIF.
      "선택세트 플랜트
      IF LS_LIST-AUSWMGWRK1 IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-AUSWMGWRK1(01)' LS_LIST-AUSWMGWRK1.
      ENDIF.
      "정보필드1
      IF LS_LIST-DUMMY10 IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-DUMMY10(01)' LS_LIST-DUMMY10.
      ENDIF.
      "정보필드2
      IF LS_LIST-DUMMY20 IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-DUMMY20(01)' LS_LIST-DUMMY20.
      ENDIF.
      "정보필드3
      IF LS_LIST-DUMMY40 IS NOT INITIAL.
        PERFORM BDCDATA_VALUE USING: 'PLMKB-DUMMY40(01)' LS_LIST-DUMMY40.
      ENDIF.

*      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '0150'.
*      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '/00'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '1501'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.

      "검사특성 체크
      SELECT SINGLE *
        FROM QPMZ
        INTO @DATA(LS_QPMZ)
        WHERE ZAEHLER = @LS_LIST-WERKS
             AND MKMNR = @LS_LIST-VERWMERKM
             AND PMETHODE <> ' '.

      IF LS_LIST-KAWERK IS NOT INITIAL OR LS_QPMZ IS NOT INITIAL.
        PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '1502'.
        PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
        PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '1502'.
        PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
      ENDIF.


    ENDLOOP.


    PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQPAA' '0150'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QMBU'.


    GS_OPTION-DISMODE = P_BATCH. "A
    GS_OPTION-UPDMODE = 'A'.      "비동기
    GS_OPTION-DEFSIZE = 'X'.      "기본 윈도우
    GS_OPTION-NOBINPT = 'X'.

    CALL TRANSACTION 'QP01'
            USING GT_BDCDATA
            OPTIONS FROM GS_OPTION
            MESSAGES INTO GT_MESSAGE.

    READ TABLE GT_MESSAGE INTO GS_MESSAGE WITH KEY MSGTYP = 'S'
                                                   MSGID  = 'QP'
                                                   MSGNR  = '063'.
    IF SY-SUBRC EQ 0.
      "BDC 성공
      LS_LIST-STATUS_ICON  = ICON_LED_GREEN.
      LS_LIST-MESSAGE = '자재 ' && GS_MESSAGE-MSGV2 && '검사계획그룹 [' && GS_MESSAGE-MSGV1 && '] 생성 성공'.

    ELSE.
      "BDC 실패
      READ TABLE GT_MESSAGE INTO GS_MESSAGE WITH KEY MSGTYP = 'E'.

      LS_LIST-STATUS_ICON  = ICON_LED_RED.

      CALL FUNCTION 'MESSAGE_TEXT_BUILD'
        EXPORTING
          MSGID               = GS_MESSAGE-MSGID
          MSGNR               = GS_MESSAGE-MSGNR
          MSGV1               = GS_MESSAGE-MSGV1
          MSGV2               = GS_MESSAGE-MSGV2
          MSGV3               = GS_MESSAGE-MSGV3
          MSGV4               = GS_MESSAGE-MSGV4
        IMPORTING
          MESSAGE_TEXT_OUTPUT = LS_LIST-MESSAGE.

      IF LS_LIST-MESSAGE EQ TEXT-T02 "*** T100에 메시지가 없습니다 ***
      OR LS_LIST-MESSAGE IS INITIAL.
        LS_LIST-MESSAGE = '검사계획 생성 중 오류 발생'.
      ENDIF.
    ENDIF.

    MODIFY PT_LIST FROM LS_LIST TRANSPORTING STATUS_ICON MESSAGE
                                               WHERE MATNR = LS_LIST-MATNR
                                                   AND WERKS = LS_LIST-WERKS
                                                   AND STTAG = LS_LIST-STTAG.
    CLEAR  LS_LIST.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form bdcdata_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM BDCDATA_SCREEN  USING    VALUE(P_BEGIN)
                                               VALUE(P_PROGRAM)
                                               VALUE(P_DYNPRO).
  APPEND VALUE #(
    DYNBEGIN = P_BEGIN
    PROGRAM = P_PROGRAM
    DYNPRO = P_DYNPRO
    ) TO GT_BDCDATA.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form BDCDATA_VALUE
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM BDCDATA_VALUE  USING    VALUE(P_FNAM)
                                              VALUE(P_FVAL).
  APPEND VALUE #(
  FNAM = P_FNAM
  FVAL = P_FVAL
  ) TO GT_BDCDATA.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form HOTSPOT_CLICK
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_COLUMN_ID
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM HOTSPOT_CLICK  USING    P_COLUMN_ID
                             PS_ROW_NO TYPE LVC_S_ROID.
  READ TABLE GT_LIST INDEX PS_ROW_NO-ROW_ID INTO GS_LIST.
  CASE P_COLUMN_ID.
    WHEN 'MATNR' OR 'WERKS' OR 'STTAG'.


      SELECT *
     FROM MAPL AS A INNER JOIN PLKO AS B
     ON A~PLNTY = B~PLNTY
     AND A~PLNNR = B~PLNNR
     INTO TABLE @DATA(LT_MAPL)
     WHERE A~MATNR = @GS_LIST-MATNR
         AND A~WERKS = @GS_LIST-WERKS
         AND B~VERWE = @GS_LIST-VERWE
         AND B~STATU = @GS_LIST-STATU
         AND B~DELKZ <> 'X'
         AND B~LOEKZ <> 'X'.

      IF LT_MAPL IS NOT INITIAL.
        SET PARAMETER ID 'MAT' FIELD GS_LIST-MATNR.
        SET PARAMETER ID 'WRK' FIELD GS_LIST-WERKS.
        SET PARAMETER ID 'STT' FIELD GS_LIST-STTAG.
        SET PARAMETER ID 'PLN' FIELD ' '.
        CALL TRANSACTION 'QP03' AND SKIP FIRST SCREEN.
      ELSE.
        MESSAGE S009 DISPLAY LIKE 'E'. "검사계획이 존재하지 않습니다..
      ENDIF.
  ENDCASE.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form CREATE_PLAN
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM CREATE_PLAN TABLES   PT_LIST STRUCTURE GT_LIST..
  DATA: LT_ROW   TYPE LVC_T_ROW,
        LS_ROW   LIKE LINE OF LT_ROW,
        LT_LIST  LIKE TABLE OF GT_LIST,
        LS_LIST  LIKE GS_LIST,
        LV_ERROR,
        LV_VALID TYPE C.
  CLEAR: LT_LIST[], LT_LIST, LV_ERROR.

  CALL METHOD GR_ALV->CHECK_CHANGED_DATA
    IMPORTING
      E_VALID = LV_VALID.

  READ TABLE PT_LIST TRANSPORTING NO FIELDS WITH KEY MARK = 'X'.
  IF SY-SUBRC IS NOT INITIAL.
    MESSAGE S001 DISPLAY LIKE 'E'. "선택된 데이터가 없습니다.
    EXIT.
  ENDIF.

  LOOP AT PT_LIST INTO LS_LIST WHERE MARK = 'X'.
    IF LS_LIST-STATUS_ICON = ICON_LED_RED.
      MESSAGE S006 DISPLAY LIKE 'E'. "오류가 존재하는 라인이 포함되어 있습니다. 확인 후 다시 실행하세요.
      LV_ERROR = 'X'.
    ELSEIF LS_LIST-STATUS_ICON = ICON_LED_GREEN.
      MESSAGE S008 DISPLAY LIKE 'E'. "기처리 건이 포함되어 있습니다. 확인 후 다시 실행하세요.
      LV_ERROR = 'X'.
    ENDIF.
  ENDLOOP.

  CHECK LV_ERROR IS INITIAL.

  PERFORM BDC_DATA_SET TABLES GT_LIST.

  PERFORM REFRESH_ALV_LIST.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form REFRESH_ALV_LIST
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM REFRESH_ALV_LIST.
  DATA: LS_STBL TYPE LVC_S_STBL.

  LS_STBL-ROW = 'X'.
  LS_STBL-COL = 'X'.
  CALL METHOD GR_ALV->REFRESH_TABLE_DISPLAY
    EXPORTING
      IS_STABLE = LS_STBL.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form DATA_CHANGED
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> ER_DATA_CHANGED
*&---------------------------------------------------------------------*
FORM DATA_CHANGED  USING    PR_DATA_CHANGED TYPE REF TO CL_ALV_CHANGED_DATA_PROTOCOL.
  DATA: LS_GOOD_CELLS TYPE LVC_S_MODI.


  LOOP AT PR_DATA_CHANGED->MT_GOOD_CELLS INTO LS_GOOD_CELLS.
    IF LS_GOOD_CELLS-FIELDNAME = 'MARK'.
      READ TABLE GT_LIST INTO GS_LIST INDEX LS_GOOD_CELLS-ROW_ID.

      GS_LIST-MARK = LS_GOOD_CELLS-VALUE.
      MODIFY GT_LIST FROM GS_LIST TRANSPORTING MARK
                                                   WHERE MATNR = GS_LIST-MATNR
                                                       AND WERKS = GS_LIST-WERKS
                                                       AND STTAG = GS_LIST-STTAG.
    ENDIF.
  ENDLOOP.

  PERFORM REFRESH_ALV_LIST.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form EXCLUDE_TOOLBAR
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM EXCLUDE_TOOLBAR .
  DATA:LS_EXCLUDE TYPE UI_FUNC.

  LS_EXCLUDE = CL_GUI_ALV_GRID=>MC_FC_LOC_UNDO.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_PASTE.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_CUT.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_COPY.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_MB_PASTE.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_PASTE_NEW_ROW.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_COPY_ROW.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_DELETE_ROW.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_INSERT_ROW.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_PRINT.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.
  LS_EXCLUDE =  CL_GUI_ALV_GRID=>MC_FC_LOC_APPEND_ROW.
  APPEND LS_EXCLUDE TO GT_EXCLUDE.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form HANDLE_TOOLBAR
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_OJBECT
*&      --> E_INTERACTIVE
*&---------------------------------------------------------------------*
FORM HANDLE_TOOLBAR  USING P_OBJECT TYPE REF TO CL_ALV_EVENT_TOOLBAR_SET
                       P_INTERACTIVE TYPE CHAR01.


  DATA : LS_TOOLBAR TYPE STB_BUTTON,
         LV_TABIX   TYPE SY-TABIX.



  LOOP AT P_OBJECT->MT_TOOLBAR INTO LS_TOOLBAR.
    CASE LS_TOOLBAR-FUNCTION.
      WHEN '&SELALL'.
    ENDCASE.
  ENDLOOP.


  CLEAR LS_TOOLBAR.

  LS_TOOLBAR-FUNCTION = 'SELECT'.
  LS_TOOLBAR-ICON = ICON_SELECT_ALL.
  LS_TOOLBAR-QUICKINFO = TEXT-031.
*  ls_toolbar-text = TEXT-031.
  LS_TOOLBAR-BUTN_TYPE = 0.

  READ TABLE P_OBJECT->MT_TOOLBAR WITH KEY FUNCTION = '&&SEP03' "구분자 |
                                  TRANSPORTING NO FIELDS.
  IF SY-SUBRC = 0.
    LV_TABIX = SY-TABIX.
    INSERT LS_TOOLBAR INTO P_OBJECT->MT_TOOLBAR
                      INDEX LV_TABIX.
  ELSE.
    APPEND LS_TOOLBAR TO P_OBJECT->MT_TOOLBAR.
  ENDIF.



  CLEAR LS_TOOLBAR.
  LS_TOOLBAR-FUNCTION = 'UNSELECT'.
  LS_TOOLBAR-ICON = ICON_DESELECT_ALL.
  LS_TOOLBAR-QUICKINFO = TEXT-032.
*  ls_toolbar-text = TEXT-032.
  LS_TOOLBAR-BUTN_TYPE = 0.

  READ TABLE P_OBJECT->MT_TOOLBAR WITH KEY FUNCTION = '&&SEP03' "구분자 |
                                  TRANSPORTING NO FIELDS.
  IF SY-SUBRC = 0.
    LV_TABIX = SY-TABIX.
    INSERT LS_TOOLBAR INTO P_OBJECT->MT_TOOLBAR
                      INDEX LV_TABIX.
  ELSE.
    APPEND LS_TOOLBAR TO P_OBJECT->MT_TOOLBAR.
  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form HANDLE_USER_COMMAND
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_UCOMM
*&---------------------------------------------------------------------*
FORM HANDLE_USER_COMMAND  USING   P_UCOMM TYPE SY-UCOMM.

  IF P_UCOMM = 'SELECT'.
    LOOP AT GT_LIST INTO GS_LIST.
      GS_LIST-MARK = 'X'.
      MODIFY GT_LIST FROM GS_LIST TRANSPORTING MARK.
    ENDLOOP.
  ELSEIF P_UCOMM = 'UNSELECT'.
    LOOP AT GT_LIST INTO GS_LIST.
      GS_LIST-MARK = ' '.
      MODIFY GT_LIST FROM GS_LIST TRANSPORTING MARK.
    ENDLOOP.
  ENDIF.

  PERFORM REFRESH_ALV_LIST.
ENDFORM.
