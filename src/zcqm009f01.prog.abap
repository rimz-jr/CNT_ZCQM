*&---------------------------------------------------------------------*
*& Include          ZCQM009F01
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

  "조건 세팅
  P_WERK = 'CTD1'.
  P_MATNR = 6001419.
  CONDENSE P_MATNR NO-GAPS.
  P_CHARG = SY-DATUM.
  P_ART = '01A'.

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

ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_lot
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM CREATE_LOT .
  DATA: LS_QALS  TYPE QALS,
        LS_RMQED TYPE RMQED.
  DATA: LT_HOLIDAY TYPE TABLE OF ISCAL_DAY.
  DATA: LT_RETURN TYPE TABLE OF BAPIRET2.
  DATA: LV_MATNR TYPE BAPIBATCHKEY-MATERIAL.

  IF P_CHECK IS NOT INITIAL.
    "공휴일 체크
    CALL FUNCTION 'HOLIDAY_GET'
      EXPORTING
        HOLIDAY_CALENDAR           = 'KR'
        FACTORY_CALENDAR           = 'KR'
        DATE_FROM                  = SY-DATUM
        DATE_TO                    = SY-DATUM
      TABLES
        HOLIDAYS                   = LT_HOLIDAY
      EXCEPTIONS
        FACTORY_CALENDAR_NOT_FOUND = 1
        HOLIDAY_CALENDAR_NOT_FOUND = 2
        DATE_HAS_INVALID_FORMAT    = 3
        DATE_INCONSISTENCY         = 4
        OTHERS                     = 5.

    READ TABLE LT_HOLIDAY TRANSPORTING NO FIELDS WITH KEY DATE = SY-DATUM.
    IF SY-SUBRC IS INITIAL.
      MESSAGE S016 DISPLAY LIKE 'E'. "공장달력의 공휴일이므로 검사 생성을 중단합니다
      RETURN.
    ENDIF.
  ENDIF.

  "SEARCH BATCH
  SELECT SINGLE CHARG
    FROM MCH1
    INTO @P_CHARG
    WHERE MATNR = @P_MATNR
        AND CHARG = @P_CHARG.
  IF SY-SUBRC IS NOT INITIAL.
    LV_MATNR = P_MATNR.

    "CREATE BATCH
    CALL FUNCTION 'BAPI_BATCH_CREATE'
      EXPORTING
        MATERIAL = LV_MATNR
        BATCH    = P_CHARG
        PLANT    = P_WERK
*       BATCHATTRIBUTES            =
*       BATCHCONTROLFIELDS         =
*       BATCHSTORAGELOCATION       =
*       INTERNALNUMBERCOM          =
*       EXTENSION1                 =
*       MATERIAL_EVG               =
*       MATERIAL_LONG              =
*   IMPORTING
*       BATCH    =
*       BATCHATTRIBUTES            =
      TABLES
        RETURN   = LT_RETURN.

    READ TABLE LT_RETURN TRANSPORTING NO FIELDS WITH KEY TYPE = 'S' ID = '12' NUMBER = '128'.
    IF SY-SUBRC IS NOT INITIAL.
      MESSAGE S015 DISPLAY LIKE 'E'. "배치 생성중 오류가 발생하였습니다.
      RETURN.
    ENDIF.
  ENDIF.


  "로트 생성
  LS_QALS-MANDANT = SY-MANDT.
  LS_QALS-WERK = P_WERK.
  LS_QALS-ART = P_ART.
  LS_QALS-HERKUNFT = '01'.
  LS_QALS-MATNR = P_MATNR.
  LS_QALS-LIFNR = '0000030000'. "씨엔티드림
  LS_QALS-EKORG = 'CTD1'. "씨엔티드림
  LS_QALS-LOSMENGE = '1'.
  LS_QALS-CHARG = P_CHARG.

  LS_RMQED-DBS_STEUER = '01'.
  LS_RMQED-DBS_FLAG = 'X'.

  CALL FUNCTION 'QPL1_INITIALIZE'
    EXPORTING
      I_LOT_DATA_ONLY = 'X'.

  CALL FUNCTION 'QPL1_INSPECTION_LOT_CREATE'
    EXPORTING
      QALS_IMP  = LS_QALS
      RMQED_IMP = LS_RMQED
*     IV_AUTH_CHECK         =
    IMPORTING
*     E_KZSKIPLOT           =
*     E_PRUEFLOS            =
      E_QALS    = LS_QALS
*     SUBRC     =
*     E_SKIP_TO_STOCK       =
*     E_RETURN  =
    .

  CALL FUNCTION 'QPL1_UPDATE_MEMORY'
    EXPORTING
      I_QALS  = LS_QALS
      I_UPDKZ = 'I'
*     I_RMQED = RMQED
*     I_DUMMY =
    .

  CALL FUNCTION 'QPL1_INSPECTION_LOTS_POSTING'.
  COMMIT WORK AND WAIT.

  IF SY-SUBRC IS INITIAL.
    SELECT SINGLE PRUEFLOS
      FROM QALS
      INTO @DATA(LV_PRUEFLOS)
      WHERE PRUEFLOS = @LS_QALS-PRUEFLOS.
    IF SY-SUBRC IS INITIAL.
      MESSAGE S013 WITH P_WERK LV_PRUEFLOS. "검사로트 &1 &2 가 생성되었습니다.
    ELSE.
      MESSAGE S014 DISPLAY LIKE 'E'. "검사로트 생성 중 오류 발생하였습니다.
    ENDIF.
  ELSE.
    MESSAGE S014 DISPLAY LIKE 'E'. "검사로트 생성 중 오류 발생하였습니다.
  ENDIF.

ENDFORM.
