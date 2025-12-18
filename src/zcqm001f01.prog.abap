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
  SSCRFIELDS-FUNCTXT_01 = ICON_EXPORT && '검사특성 양식'.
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
  DATA : LV_FORM    LIKE WWWDATATAB-OBJID,
         LS_WWWDATA LIKE WWWDATATAB.
  DATA : LV_DOCUMENT TYPE  STRING,
         LV_FNAME    LIKE RLGRAP-FILENAME.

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
      IF <FS_EXCEL>-COL = 2. "효력시작일 . - / 제거
        REPLACE ALL OCCURRENCES OF '.' IN <FS_EXCEL>-VALUE WITH ''.
        REPLACE ALL OCCURRENCES OF '-' IN <FS_EXCEL>-VALUE WITH ''.
        REPLACE ALL OCCURRENCES OF '/' IN <FS_EXCEL>-VALUE WITH ''.
        CONDENSE <FS_EXCEL>-VALUE NO-GAPS.
      ENDIF.
      <FS> = <FS_EXCEL>-VALUE.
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
  "사전지시자 유효성검사용
  SELECT *
    FROM TQ27
    INTO TABLE @DATA(LT_TQ27).
  "마스터검사특성 유효성검사용
  SELECT *
    FROM QPMK
    INTO TABLE @DATA(LT_QPMK).

  "유효성검사
  LOOP AT GT_LIST INTO GS_LIST.
    GS_LIST-STATUS_ICON = ICON_LED_YELLOW.
    PERFORM CHECK_VALIDATION TABLES LT_T001W LT_TQ27 LT_QPMK CHANGING GS_LIST.
    MODIFY GT_LIST FROM GS_LIST.
  ENDLOOP.

  "중복체크
  LT_UPLOAD[] = GT_UPLOAD[].
  SORT LT_UPLOAD.
  DESCRIBE TABLE LT_UPLOAD LINES DATA(LV_LINES1).
  DELETE ADJACENT DUPLICATES FROM LT_UPLOAD COMPARING MKMNR.
  DESCRIBE TABLE LT_UPLOAD LINES DATA(LV_LINES2).
  IF LV_LINES1 <> LV_LINES2.

    MESSAGE S007 DISPLAY LIKE 'E'. "중복값이 존재합니다
    GV_SUBRC = 4.
    EXIT.
  ENDIF.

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
  SET HANDLER G_EVENT_RECEIVER01->ON_HOTSPOT FOR GR_ALV ACTIVATION 'X'.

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
      WHEN 'STATUS_ICON'.
        GS_FCAT-COLTEXT = '상태'.
*        GS_FCAT-COLTEXT = TEXT-001.
      WHEN 'MESSAGE'.
        GS_FCAT-COLTEXT = '결과메시지'.
*        GS_FCAT-NO_OUT = 'X'.
      WHEN 'WERKS'.

      WHEN 'GUELTIGAB'.

      WHEN 'MKMNR'.
        GS_FCAT-COLTEXT = '마스터검사특성'.
        GS_FCAT-HOTSPOT = 'X'.
      WHEN 'VSTEUERKZ'.
        GS_FCAT-COLTEXT = '지시자 사전설정'.
      WHEN 'LOEKZ'.
        GS_FCAT-NO_OUT = 'X'.
      WHEN 'KONSISTENT'.
        GS_FCAT-NO_OUT = 'X'.
      WHEN 'KURZTEXT'.

      WHEN 'SORTFELD'.

      WHEN 'DUMMY10'.

      WHEN 'DUMMY20'.

      WHEN 'DUMMY40'.

        "기타언어
      WHEN 'SPRACHE'.

      WHEN 'SPRTEXT'.

        "검사방법
      WHEN 'PMTNR'.

      WHEN 'KAWERK'.

      WHEN 'PMVERSION'.

        "수량데이터
      WHEN 'STELLEN'.
        GS_FCAT-COLTEXT = '소수자리수'.

      WHEN 'MASSEINHSW'.
        GS_FCAT-REF_FIELD = ' '.
        GS_FCAT-REF_TABLE = ' '.

      WHEN 'SOLLWERT'.

      WHEN 'TOLERANZUN'.

      WHEN 'TOLERANZOB'.

        "카탈로그
      WHEN 'AUSWMENGE1'.
        GS_FCAT-COLTEXT = '선택세트'.

      WHEN 'AUSWMGWRK1'.
        GS_FCAT-COLTEXT = '플랜트'.

      WHEN 'CODEGRQUAL'.
        GS_FCAT-COLTEXT = '결함코드그룹'.

      WHEN 'CODEQUAL'.
        GS_FCAT-COLTEXT = '결함코드'.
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
  PERFORM SAVE_TEMPLATE USING LV_SAVEPATH 'Z_QM001_QS21'.
ENDFORM.
FORM SET_SAVE_PATH CHANGING PV_SAVEPATH.
  DATA : LV_PATH          TYPE STRING,
         LV_SAVE_FILENAME TYPE STRING.
  DATA(LV_FILENAME) = |검사특성 양식| & |.xlsx|.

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

  CALL FUNCTION 'DOWNLOAD_WEB_OBJECT'
    EXPORTING
      KEY         = LS_WWWDATA
      DESTINATION = LV_FILE.

  " 다운로드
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
*    GS_LAYO-EXCP_FNAME = 'LIGHT'.
*    GS_LAYO-EXCP_LED = 'X'.
*    GS_LAYO-INFO_FNAME = 'COLOR'  . " row
*    GS_LAYO-CTAB_FNAME = 'CTAB'. " cell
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
FORM CHECK_VALIDATION  TABLES   PT_T001W STRUCTURE T001W
                                PT_TQ27 STRUCTURE TQ27
                                PT_QPMK STRUCTURE QPMK
                       CHANGING PS_LIST LIKE GS_LIST.

  IF PS_LIST-WERKS      IS INITIAL  "플랜트
    OR PS_LIST-GUELTIGAB  IS INITIAL  "효력시작일
    OR PS_LIST-MKMNR    IS INITIAL "검사특성
    OR PS_LIST-VSTEUERKZ  IS INITIAL  "지시자 사전설정
    OR PS_LIST-KURZTEXT   IS INITIAL  "내역
    OR PS_LIST-SORTFELD   IS INITIAL. "검색필드
    PS_LIST-MESSAGE = '필수값이 누락되었습니다'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

  SORT: PT_T001W, PT_TQ27, PT_QPMK.
  READ TABLE PT_T001W WITH KEY WERKS = PS_LIST-WERKS BINARY SEARCH .
  IF SY-SUBRC IS NOT INITIAL.
    PS_LIST-MESSAGE = '존재하지 않는 플랜트입니다.'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

  READ TABLE PT_QPMK WITH KEY ZAEHLER = PS_LIST-WERKS MKMNR = PS_LIST-MKMNR  BINARY SEARCH .
  IF SY-SUBRC IS INITIAL.
    PS_LIST-MESSAGE = '이미 생성된 검사특성입니다.'.
    PS_LIST-STATUS_ICON = ICON_LED_RED.
  ENDIF.

  READ TABLE PT_TQ27 WITH KEY STEUERKZ = PS_LIST-VSTEUERKZ BINARY SEARCH .
  IF SY-SUBRC IS NOT INITIAL.
    PS_LIST-MESSAGE = '존재하지 않는 사전제어지시자입니다.'.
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
FORM BDC_DATA_SET CHANGING PS_LIST LIKE GS_LIST.

  CLEAR: GT_BDCDATA, GT_MESSAGE, GS_MESSAGE.


  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0100'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=/00',
                                                 'QPMK-WERKS' PS_LIST-WERKS,
                                                 'QPMK-MKMNR' PS_LIST-MKMNR,
                                                 'QPMK-GUELTIGAB' PS_LIST-GUELTIGAB.

  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=/00',
                                                 'RMQSD-VSTEUERKZ' PS_LIST-VSTEUERKZ,
                                                 'QPMK-LOEKZ' '2',
                                                 'QPMK-KONSISTENT' '',
                                                 'VSKT-KURZTEXT' PS_LIST-KURZTEXT,
                                                 'QPMK-SORTFELD' PS_LIST-SORTFELD,
                                                 'QPMK-DUMMY10' PS_LIST-DUMMY10,
                                                 'QPMK-DUMMY20' PS_LIST-DUMMY20,
                                                 'QPMK-DUMMY40' PS_LIST-DUMMY40.

  CASE PS_LIST-VSTEUERKZ.
    WHEN 'C000'. "정성 특성
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0100'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-PRUEFKAT' 'X',
*                                                     'RQMST-STICHPR' 'X',
*                                                     'RQMST-ESTUKZ5' 'X',
**                                                       'RQMST-RZWANG4' 'X',
*                                                     'RQMST-FEHLREC' 'X'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-DOKUKZ1' 'X',
*                                                     'RQMST-PUMFKZ4' 'X',
*                                                     'RQMST-AENDBELEG' 'X',
*                                                     'RQMST-DRUCK1' 'X'.
    WHEN 'C010'. "질적
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0100'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-PRUEFKAT' 'X',
*                                                     'RQMST-STICHPR' 'X',
*                                                     'RQMST-ESTUKZ3' 'X',
*                                                     'RQMST-RZWANG4' 'X',
*                                                     'RQMST-FEHLREC' 'X'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-DOKUKZ1' 'X',
*                                                     'RQMST-PUMFKZ4' 'X',
*                                                     'RQMST-AENDBELEG' 'X',
*                                                     'RQMST-DRUCK1' 'X'.
    WHEN 'C100'. "수량 상한/하한
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0100'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-TOLERUNTEN' 'X',
*                                                     'RQMST-TOLEROBEN' 'X',
*                                                     'RQMST-STICHPR' 'X',
*                                                     'RQMST-RZWANG4' 'X',
*                                                     'RQMST-ESTUKZ3' 'X'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-DOKUKZ1' 'X',
*                                                     'RQMST-PUMFKZ4' 'X',
*                                                     'RQMST-MESSWERTE' 'X',
*                                                     'RQMST-AENDBELEG' 'X',
*                                                     'RQMST-DRUCK1' 'X',
*                                                     'RQMST-KEINEFORMEL' 'X'.

    WHEN 'C200'. "수량 하한
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0100'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-TOLERUNTEN' 'X',
*                                                     'RQMST-STICHPR' 'X',
*                                                     'RQMST-RZWANG4' 'X',
*                                                     'RQMST-ESTUKZ3' 'X'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-DOKUKZ1' 'X',
*                                                     'RQMST-PUMFKZ4' 'X',
*                                                     'RQMST-MESSWERTE' 'X',
*                                                     'RQMST-AENDBELEG' 'X',
*                                                     'RQMST-DRUCK1' 'X',
*                                                     'RQMST-KEINEFORMEL' 'X'.

    WHEN 'C300'. "수량 상한
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0100'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-TOLEROBEN' 'X',
*                                                     'RQMST-STICHPR' 'X',
*                                                     'RQMST-RZWANG4' 'X',
*                                                     'RQMST-ESTUKZ3' 'X'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPLQSS0' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ENT1'.
*                                                     'RQMST-DOKUKZ1' 'X',
*                                                     'RQMST-PUMFKZ4' 'X',
*                                                     'RQMST-MESSWERTE' 'X',
*                                                     'RQMST-AENDBELEG' 'X',
*                                                     'RQMST-DRUCK1' 'X',
*                                                     'RQMST-KEINEFORMEL' 'X'.

  ENDCASE.


  "언어
  IF GS_LIST-SPRTEXT IS NOT INITIAL.
    PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WS'.

    PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0102'.
    PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT',
                                                   'VSKT-SPRACHE(02)'   'EN',
                                                   'VSKT-KURZTEXT(02)' PS_LIST-SPRTEXT.
  ENDIF.

  "검사방법
  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=ML'.

  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0103'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT',
                                                 'RMQSD-PMTNR(01)'       PS_LIST-PMTNR,
                                                 'RMQSD-PMWERK(01)'     PS_LIST-KAWERK,
                                                 'RMQSD-PMVERSION(01)' PS_LIST-PMVERSION.

  "수량특성
  CASE PS_LIST-VSTEUERKZ.
    WHEN 'C100'.
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QD'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0108'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT',
                                                     'QPMK-STELLEN'         PS_LIST-STELLEN,
                                                     'RMQSD-MASSEINHSW' PS_LIST-MASSEINHSW,
                                                     'QFLTP-SOLLWERT'     PS_LIST-SOLLWERT,
                                                   'QFLTP-TOLERANZUN'  PS_LIST-TOLERANZUN,
                                                     'QFLTP-TOLERANZOB'  PS_LIST-TOLERANZOB.
    WHEN 'C200'.
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QD'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0108'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT',
                                                     'QPMK-STELLEN'         PS_LIST-STELLEN,
                                                     'RMQSD-MASSEINHSW' PS_LIST-MASSEINHSW,
                                                     'QFLTP-SOLLWERT'     PS_LIST-SOLLWERT,
                                                   'QFLTP-TOLERANZUN'  PS_LIST-TOLERANZUN.
    WHEN 'C300'.
      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=QD'.

      PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0108'.
      PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT',
                                                     'QPMK-STELLEN'         PS_LIST-STELLEN,
                                                     'RMQSD-MASSEINHSW' PS_LIST-MASSEINHSW,
                                                     'QFLTP-SOLLWERT'     PS_LIST-SOLLWERT,
                                                     'QFLTP-TOLERANZOB'  PS_LIST-TOLERANZOB.
  ENDCASE.

  "카탈로그
  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=KT'.
  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0106'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=WEIT'.

  CASE PS_LIST-VSTEUERKZ.
    WHEN 'C000' OR 'C010'. "정성 특성
      PERFORM BDCDATA_VALUE USING: 'QPMZ-AUSWMENGE1'  PS_LIST-AUSWMENGE1,
                                                     'QPMZ-AUSWMGWRK1' PS_LIST-AUSWMGWRK1,
                                                     'QPMK-CODEQUAL'      PS_LIST-CODEQUAL,
                                                     'QPMK-CODEGRQUAL'  PS_LIST-CODEGRQUAL.
    WHEN OTHERS.
      PERFORM BDCDATA_VALUE USING: 'QPMK-CODEQUAL'      PS_LIST-CODEQUAL,
                                                     'QPMK-CODEGRQUAL'  PS_LIST-CODEGRQUAL.
  ENDCASE.

  "SAVE
  PERFORM BDCDATA_SCREEN USING 'X' 'SAPMQSDA' '0101'.
  PERFORM BDCDATA_VALUE USING: 'BDC_OKCODE' '=BU'.


  GS_OPTION-DISMODE = P_BATCH. "A
  GS_OPTION-UPDMODE = 'A'.      "비동기
  GS_OPTION-DEFSIZE = 'X'.      "기본 윈도우

  CALL TRANSACTION 'QS21'
          USING GT_BDCDATA
          OPTIONS FROM GS_OPTION
          MESSAGES INTO GT_MESSAGE.

  READ TABLE GT_MESSAGE INTO GS_MESSAGE WITH KEY MSGTYP = 'S'
                                                 MSGID  = 'QS'
                                                 MSGNR  = '190'.
  IF SY-SUBRC EQ 0.
    "BDC 성공
    PS_LIST-STATUS_ICON  = ICON_LED_GREEN.
    PS_LIST-MESSAGE = '검사특성 [' && GS_MESSAGE-MSGV2 && '] 생성 성공'.

  ELSE.
    "BDC 실패
    READ TABLE GT_MESSAGE INTO GS_MESSAGE WITH KEY MSGTYP = 'E'.

    PS_LIST-STATUS_ICON  = ICON_LED_RED.

    CALL FUNCTION 'MESSAGE_TEXT_BUILD'
      EXPORTING
        MSGID               = GS_MESSAGE-MSGID
        MSGNR               = GS_MESSAGE-MSGNR
        MSGV1               = GS_MESSAGE-MSGV1
        MSGV2               = GS_MESSAGE-MSGV2
        MSGV3               = GS_MESSAGE-MSGV3
        MSGV4               = GS_MESSAGE-MSGV4
      IMPORTING
        MESSAGE_TEXT_OUTPUT = PS_LIST-MESSAGE.

    IF PS_LIST-MESSAGE EQ TEXT-T02 "*** T100에 메시지가 없습니다 ***
    OR PS_LIST-MESSAGE IS INITIAL.
      PS_LIST-MESSAGE = '검사특성 생성 중 오류 발생'.
    ENDIF.
  ENDIF.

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
    WHEN 'MKMNR'.

      SELECT SINGLE *
        FROM QPMK
        WHERE ZAEHLER = @GS_LIST-WERKS
        AND MKMNR = @GS_LIST-MKMNR
        INTO @DATA(LT_QPMK).

      IF LT_QPMK IS NOT INITIAL.
        SET PARAMETER ID 'WRK' FIELD GS_LIST-WERKS.
        SET PARAMETER ID 'PMK' FIELD GS_LIST-MKMNR.
        CALL TRANSACTION 'QS24' AND SKIP FIRST SCREEN.
      ELSE.
        MESSAGE S009 DISPLAY LIKE 'E' WITH GS_LIST-WERKS GS_LIST-MKMNR. "마스터검사특성 &1 &2 이 존재하지 않습니다.
      ENDIF.
  ENDCASE.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form CREATE_CHARACTERISTICS
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM CREATE_CHARACTERISTICS TABLES   PT_LIST STRUCTURE GT_LIST..
  DATA: LT_ROW   TYPE LVC_T_ROW,
        LS_ROW   LIKE LINE OF LT_ROW,
        LT_LIST  LIKE TABLE OF GT_LIST,
        LS_LIST  LIKE GS_LIST,
        LV_ERROR.
  CLEAR: LT_LIST[], LT_LIST, LS_LIST, LV_ERROR.

  CALL METHOD GR_ALV->GET_SELECTED_ROWS
    IMPORTING
      ET_INDEX_ROWS = LT_ROW.

  IF LT_ROW IS INITIAL.
    MESSAGE S001 DISPLAY LIKE 'E'. "선택된 데이터가 없습니다.
  ENDIF.

  LOOP AT LT_ROW INTO LS_ROW.
    READ TABLE PT_LIST INTO LS_LIST INDEX LS_ROW-INDEX.
    IF LS_LIST-STATUS_ICON = ICON_LED_RED.
      MESSAGE S006 DISPLAY LIKE 'E'. "오류가 존재하는 라인이 포함되어 있습니다. 확인 후 다시 실행하세요.
      LV_ERROR = 'X'.
    ELSEIF LS_LIST-STATUS_ICON = ICON_LED_GREEN.
      MESSAGE S008 DISPLAY LIKE 'E'. "기처리 건이 포함되어 있습니다. 확인 후 다시 실행하세요.
      LV_ERROR = 'X'.
    ENDIF.
    APPEND LS_LIST TO LT_LIST[]..

  ENDLOOP.

  CHECK LV_ERROR IS INITIAL.

  LOOP AT LT_LIST[] INTO LS_LIST.
    PERFORM BDC_DATA_SET CHANGING LS_LIST.

    LOOP AT PT_LIST TRANSPORTING NO FIELDS WHERE MKMNR = LS_LIST-MKMNR.
      MODIFY PT_LIST FROM LS_LIST.
    ENDLOOP.

  ENDLOOP.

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
