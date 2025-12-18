*&---------------------------------------------------------------------*
*& Include          ZCQM003F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form INITIALIZATION
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM initialization .
*  P_QPLOS = '10000025870'.
  p_fname = 'C:\temp'.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form VALUE_REQUEST_P_FNAME
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM value_request_p_fname .
  DATA lv_string TYPE string.

  CALL METHOD cl_gui_frontend_services=>directory_browse
    EXPORTING
      window_title    = 'Path'              " Title of Browsing Window
*     INITIAL_FOLDER  = PA_FUP                 " Start Browsing Here
    CHANGING
      selected_folder = lv_string                 " Folder Selected By User
*        EXCEPTIONS
*     CNTL_ERROR      = 1                " Control error
*     ERROR_NO_GUI    = 2                " No GUI available
*     NOT_SUPPORTED_BY_GUI = 3                " GUI does not support this
*     OTHERS          = 4
    .

  p_fname = lv_string.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form CHECK_VALIDATION
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM check_validation.
*  DATA: LS_QALS TYPE QALS.

  CLEAR: gs_qals.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = p_qplos
    IMPORTING
      output = p_qplos.



  SELECT SINGLE *
    FROM qals
    INTO CORRESPONDING FIELDS OF @gs_qals
    WHERE prueflos = @p_qplos.

  IF sy-subrc IS NOT INITIAL.
    MESSAGE s003 DISPLAY LIKE 'E'. "데이터가 없습니다.
    gv_subrc = 4.
    RETURN.
  ELSEIF gs_qals-stat35 <> 'X'.
    MESSAGE s017 DISPLAY LIKE 'E'. "합부판정이 되지 않은 로트입니다.
    gv_subrc = 4.
    RETURN.
  ENDIF.

  IF p_fname IS INITIAL.
    MESSAGE s018 DISPLAY LIKE 'E'. "경로가 지정되지 않았습니다.
    gv_subrc = 4.
    RETURN.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_excel_ole
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_excel_ole .
  DATA: ls_zccat0011        TYPE zccat0011,
        ls_zccat0011_result TYPE zccat0011.


  CLEAR: ls_zccat0011.
  SELECT SINGLE cd_class, cd_code, lvorm, ref1, ref2, ref3, ref4, ref5
    FROM zccat0011
    INTO CORRESPONDING FIELDS OF @ls_zccat0011
    WHERE cd_class = 'QM0010'
        AND cd_code = @gs_qals-art
        AND lvorm = ' '.


  "성적서유형
  CASE ls_zccat0011-ref1.
    WHEN 'A'.     "원료 시험 성적서
      PERFORM excel_a USING ls_zccat0011.

    WHEN 'B'.     "자재입고검사성적서
      PERFORM excel_b USING ls_zccat0011.

    WHEN 'C'.     "벌크시험성적서
      PERFORM excel_c USING ls_zccat0011.

    WHEN 'D'.      "완제품시험성적서
      PERFORM excel_d USING ls_zccat0011.

  ENDCASE.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_cell
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_1
*&      --> P_2
*&      --> VALUE
*&---------------------------------------------------------------------*
FORM set_cell  USING    VALUE(pv_row)
                        VALUE(pv_col)
                        pv_value
                        pv_workbook TYPE ole2_object.
  DATA: lv_cells    TYPE ole2_object.

  CALL METHOD OF  pv_workbook 'CELLS'  = lv_cells
    EXPORTING
      #1       = pv_row   "- 행(Row)
      #2       = pv_col.  "- 열(Column)
  SET PROPERTY OF lv_cells 'VALUE' = pv_value.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form EXCEL_A
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM excel_a  USING ls_zccat0011 TYPE zccat0011.
  DATA:
*        LV_RETCODE        TYPE SOI_RET_STRING,
    lt_doc_table      LIKE w3mime OCCURS 0,
    lv_doc_size       TYPE i,
    lv_doc_type(80)   VALUE soi_doctype_excel_sheet,
    lv_doc_format(80) TYPE c,
    lv_maktx          TYPE makt-maktx,
    lv_kunnr          TYPE kna1-kunnr,
    lv_name1          TYPE lfa1-name1,
    lt_qamv           TYPE TABLE OF qamv,
    ls_qamv           TYPE qamv,
    lv_item           TYPE char40,
    lv_criteria       TYPE char40,
    lv_result         TYPE char40,
    lv_qpmethod       TYPE char40,
    lt_lines          TYPE TABLE OF tline,
    lv_longtext(150)  TYPE c,
    lv_judgment       TYPE char40,
    lv_datum          TYPE char10,
    lv_name_text      TYPE ad_namtext,
    lv_name_text1     TYPE ad_namtext,
    lv_author         TYPE char20,
    lv_reviewer       TYPE char20,
    lv_approver       TYPE char20,
    lv_mseh           TYPE mseh6.
  DATA:
    lv_application TYPE ole2_object,
    lv_workbook    TYPE ole2_object,
    lv_cells       TYPE ole2_object,
    lv_awbk        TYPE ole2_object.
  DATA: lv_char_n(16) TYPE c, "하한 변환용
        lv_char_b(16) TYPE c, "상한 변환용
        lv_char(16)   TYPE c, "결과 변환용
        lv_row        TYPE i VALUE 11,
        lv_name       TYPE thead-tdname.
  DATA : ls_wwwdata TYPE wwwdatatab,
         lv_file    TYPE rlgrap-filename,
         lv_string  TYPE string.

  "SMW0 양식 불러오기
  CALL FUNCTION 'SAP_OI_LOAD_MIME_DATA'
    EXPORTING
      object_id        = 'ZCQM003_A'
    IMPORTING
      data_size        = lv_doc_size
      document_format  = lv_doc_format
      document_type    = lv_doc_type
    TABLES
      data_table       = lt_doc_table
    EXCEPTIONS
      object_not_found = 1
      internal_error   = 2
      OTHERS           = 3.

  SELECT SINGLE * INTO CORRESPONDING FIELDS OF ls_wwwdata
      FROM wwwdata
      WHERE objid = 'ZCQM003_A'.  "저장한 파일명

  lv_file = p_fname && '\검사성적서1 ' && '_' && p_qplos  && |.xls|.

  "다운로드
  CALL FUNCTION 'WS_DOWNLOAD'
    EXPORTING
      filename         = lv_file "'test.xls'"
      filetype         = 'BIN'
      bin_filesize     = lv_doc_size
    TABLES
      data_tab         = lt_doc_table
    EXCEPTIONS
      file_open_error  = 1
      file_write_error = 2
      invalid_filesize = 3
      invalid_type     = 5
      no_batch         = 6
      unknown_error    = 7.

  SELECT SINGLE maktx
    FROM makt
    INTO @lv_maktx
    WHERE matnr = @gs_qals-matnr
       AND spras = 3.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
    EXPORTING
      input  = gs_qals-matnr
    IMPORTING
      output = gs_qals-matnr.

  "공급업체
  IF gs_qals-herkunft = '01'.
    SELECT SINGLE name1
      FROM lfa1
      INTO @lv_name1
      WHERE lifnr = @gs_qals-lifnr.

  ELSEIF gs_qals-herkunft = '05'.
    lv_kunnr =   gs_qals-matnr+1(5).
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_kunnr
      IMPORTING
        output = lv_kunnr.

    SELECT SINGLE name1
      FROM kna1
      INTO @lv_name1
      WHERE kunnr = @lv_kunnr.
  ENDIF.

  IF gs_qals-mengeneinh = 'G'.
    DATA:lv_out TYPE qals-lmengeist.
    CALL FUNCTION 'UNIT_CONVERSION_SIMPLE'
      EXPORTING
        input                = gs_qals-lmengeist
        no_type_check        = 'X'
*       ROUND_SIGN           = ' '
        unit_in              = gs_qals-mengeneinh " 'G'
        unit_out             = 'KG'
      IMPORTING
*       ADD_CONST            =
*       DECIMALS             =
*       DENOMINATOR          =
*       NUMERATOR            =
        output               = lv_out
      EXCEPTIONS
        conversion_not_found = 1
        division_by_zero     = 2
        input_invalid        = 3
        output_invalid       = 4
        overflow             = 5
        type_invalid         = 6
        units_missing        = 7
        unit_in_not_found    = 8
        unit_out_not_found   = 9
        OTHERS               = 10.

    gs_qals-lmengeist = lv_out.
  ENDIF.

  SELECT *
    FROM qamv
    INTO CORRESPONDING FIELDS OF TABLE @lt_qamv
    WHERE prueflos = @gs_qals-prueflos.

  SELECT SINGLE MAX( pruefdatub )
    FROM qamr
    INTO @DATA(lv_pruefdatub)
    WHERE prueflos = @gs_qals-prueflos
        AND satzstatus  = 5.
  lv_datum = lv_pruefdatub.
  lv_datum = lv_datum+0(4) && |-| && lv_datum+4(2) && |-| && lv_datum+6(2).

  "OBJECT 생성
  CREATE OBJECT lv_application 'EXCEL.APPLICATION'.

*  P_FNAME = LV_FILE.

  CALL METHOD OF lv_application 'WORKBOOKS' = lv_workbook.
  CALL METHOD OF lv_workbook 'OPEN'
    EXPORTING
      #1 = lv_file.


*  SET PROPERTY OF lv_application 'VISIBLE' = 1. "0 화면 미오픈 1화면 오픈
*>> V001 - 20251210  폼속도 저하관련  수정사항
  " 1. 먼저 엑셀을 숨기고, 화면 갱신을 끕니다.
  SET PROPERTY OF lv_application 'VISIBLE' = 0. "0 화면 미오픈 1화면 오픈
  SET PROPERTY OF lv_application 'ScreenUpdating' = 0. " False
*--<<   V001 - 20251210  폼속도 저하관련  수정사항


  " Sheet 활성.
  GET PROPERTY OF lv_application 'ACTIVESHEET' = lv_workbook.

  "Cell 선택 입력
*  PERFORM SET_CELL USING: 1 1 LS_ZCCAT0011-REF2 LV_WORKBOOK. "
  PERFORM set_cell USING: 3 6 lv_maktx lv_workbook.               "원료명
  PERFORM set_cell USING: 4 6 lv_name1 lv_workbook.               "공급처
  PERFORM set_cell USING: 4 21 gs_qals-matnr lv_workbook.    "원료 코드번호
  PERFORM set_cell USING: 5 6 gs_qals-charg lv_workbook.      "로트번호
  IF lv_datum IS NOT INITIAL.
    PERFORM set_cell USING:  5 21 lv_datum lv_workbook.    "채취일자
  ENDIF.
  PERFORM set_cell USING: 6 6 gs_qals-prueflos lv_workbook. "원료시험번호
*  PERFORM SET_CELL USING: 6 21 GS_QALS-MATNR LV_WORKBOOK.  "채취자
  PERFORM set_cell USING: 7 6 gs_qals-enstehdat lv_workbook.  "입고일자
  IF ls_zccat0011-ref4 IS NOT INITIAL.
    PERFORM set_cell USING: 7 21 ls_zccat0011-ref4 lv_workbook.  "채취장소
  ENDIF.
  PERFORM set_cell USING: 8 6 gs_qals-lmengeist lv_workbook.   "입고량
  IF ls_zccat0011-ref3 IS NOT INITIAL.
    PERFORM set_cell USING: 8 21 ls_zccat0011-ref3 lv_workbook.   "채취방법
  ENDIF.
  IF ls_zccat0011-ref2 IS NOT INITIAL.
    PERFORM set_cell USING: 9 6 ls_zccat0011-ref2 lv_workbook.   "시험의뢰부서
  ENDIF.
  IF ls_zccat0011-ref5 IS NOT INITIAL.
    PERFORM set_cell USING: 9 21 ls_zccat0011-ref5 lv_workbook.   "채취량
  ENDIF.

  SORT: lt_qamv BY merknr.
  LOOP AT lt_qamv INTO ls_qamv.
    CLEAR: lv_char_n, lv_char_b, lv_char, lv_item, lv_criteria, lv_result, lv_qpmethod, lv_name_text.

    lv_row = lv_row + 1.

    "시험항목
    SPLIT ls_qamv-kurztext AT ':' INTO: DATA(lv_kurztext1) DATA(lv_kurztext2).
    lv_item = lv_kurztext1.

    PERFORM set_cell USING: lv_row 1 lv_item lv_workbook.   "시험항목


    "단위
    SELECT SINGLE mseh6
      FROM t006a
      INTO lv_mseh
      WHERE spras = 3
          AND msehi = ls_qamv-masseinhsw.


    "시험기준
    CASE ls_qamv-steuerkz+0(5).
      WHEN '  X  '. "정성 C0
        IF lv_kurztext2 IS INITIAL.
          lv_criteria = ls_qamv-kurztext.
        ELSE.
          lv_criteria = lv_kurztext2.
        ENDIF.
      WHEN 'XX XX'. "정량 C1 양쪽
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.

        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        IF ls_qamv-masseinhsw IS INITIAL.
          lv_criteria = lv_char_n && | ~ | && lv_char_b .
        ELSE.
          lv_criteria = lv_char_n && | ~ | && lv_char_b && |(| && lv_mseh && |)| .
        ENDIF.

      WHEN 'XX  X'. "정량 C2 하한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.
        lv_criteria = lv_char_n && | | && lv_mseh && | 이상| .

      WHEN 'XX X '. "정량 C3 상한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        lv_criteria = lv_char_b && | | && lv_mseh && | 이하|.

    ENDCASE.

    IF ls_qamv-dummy20 IS NOT INITIAL.
      CONCATENATE lv_criteria ls_qamv-dummy20 INTO lv_criteria SEPARATED BY ` / `.
    ENDIF.

    PERFORM set_cell USING: lv_row 6 lv_criteria lv_workbook.   "시험기준

    "시험방법
    IF ls_qamv-pmethode IS NOT INITIAL.
      SELECT SINGLE dummy40
        FROM qmtb
        INTO @lv_qpmethod
        WHERE pmtnr = @ls_qamv-pmethode
            AND werks = @ls_qamv-qmtb_werks
            AND version = @ls_qamv-pmtversion.
    ELSE.
*      LV_QPMETHOD = '자사 시험 규정'.
    ENDIF.

    PERFORM set_cell USING: lv_row 16 lv_qpmethod lv_workbook.   "시험방법

    "시험결과
    CASE ls_qamv-katab1.
      WHEN 'X'. "정성
        SELECT SINGLE b~kurztext
          FROM qamr AS a INNER JOIN
                  qpct AS b ON a~gruppe1 = b~codegruppe AND a~code1 = b~code AND a~version1 = b~version AND b~sprache = @sy-langu
          INTO @lv_result
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.

      WHEN ' '. "정량

        SELECT SINGLE mittelwert
          FROM qamr
          INTO @DATA(lv_mittelwert)
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.
        IF sy-subrc IS INITIAL.
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = lv_mittelwert
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char.
          lv_result = lv_char.
          CONDENSE lv_result NO-GAPS.
        ENDIF.
    ENDCASE.

    PERFORM set_cell USING: lv_row 21 lv_result lv_workbook.   "시험결과

    "시험자
    SELECT SINGLE c~name_text
      FROM qamr AS a INNER JOIN
               usr21 AS b ON a~pruefer = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
      INTO @lv_name_text
      WHERE prueflos = @ls_qamv-prueflos
          AND merknr = @ls_qamv-merknr.

    PERFORM set_cell USING: lv_row 26 lv_name_text lv_workbook.   "시험자

    AT FIRST.
      lv_name_text1 = lv_name_text.
    ENDAT.

  ENDLOOP.

  "채취자
  PERFORM set_cell USING: 6 21 lv_name_text1 lv_workbook.   "채취자

  "UD LONG TEXT
  CLEAR: lt_lines, lv_longtext, lv_datum.

  lv_name = sy-mandt && ls_qamv-prueflos && |L| .

  CALL FUNCTION 'READ_TEXT'
    EXPORTING
      client                  = sy-mandt
      id                      = 'QAVE'
      language                = sy-langu
      name                    = lv_name
      object                  = 'QPRUEFLOS'
*     ARCHIVE_HANDLE          = 0
*     LOCAL_CAT               = ' '
* IMPORTING
*     HEADER                  =
*     OLD_LINE_COUNTER        =
    TABLES
      lines                   = lt_lines
    EXCEPTIONS
      id                      = 1
      language                = 2
      name                    = 3
      not_found               = 4
      object                  = 5
      reference_check         = 6
      wrong_access_to_archive = 7
      OTHERS                  = 8.

  LOOP AT lt_lines INTO DATA(ls_lines).
    lv_longtext = lv_longtext && ls_lines-tdline.
  ENDLOOP.

  PERFORM set_cell USING: 28 6 lv_longtext lv_workbook.   "UD LONG TEXT

  "최종판정
  CLEAR: lv_judgment.
  SELECT SINGLE kurztext
    FROM qave AS a INNER JOIN qpct AS b ON a~vcodegrp = b~codegruppe AND a~vcode = b~code
    INTO @lv_judgment
    WHERE a~prueflos = @ls_qamv-prueflos
        AND b~katalogart = '3'
        AND sprache = @sy-langu.

  PERFORM set_cell USING: 30 1 lv_judgment lv_workbook.   "최종판정

  "판정 연월일
  SELECT SINGLE a~vaedatum, a~vdatum, a~vname, c~name_text
    FROM qave AS a LEFT OUTER JOIN
               usr21 AS b ON a~vname = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
    INTO @DATA(ls_qave)
    WHERE prueflos = @ls_qamv-prueflos.

  IF ls_qave-vaedatum IS NOT INITIAL.
    lv_datum = ls_qave-vaedatum.
  ELSE.
    lv_datum = ls_qave-vdatum.
  ENDIF.

  lv_datum = lv_datum+0(4) && |-| && lv_datum+4(2) && |-| && lv_datum+6(2).

  PERFORM set_cell USING: 30 6 lv_datum lv_workbook.   "판정 연월일

  "작성자 검토자 승인자
*  SELECT SINGLE CD_CLASS, CD_CODE, LVORM, REF1, REF2, REF3, REF4, REF5
*    FROM ZCCAT0011
*    INTO CORRESPONDING FIELDS OF @LS_ZCCAT0011_RESULT
*    WHERE CD_CLASS = 'QM0012'
*        AND CD_CODE = @GS_QALS-ART
*        AND LVORM = ' '.

*  LV_AUTHOR = LS_ZCCAT0011_RESULT-REF1 && ' (인)'.
*  LV_REVIEWER = LS_ZCCAT0011_RESULT-REF2 && ' (인)'.
*  LV_APPROVER = LS_ZCCAT0011_RESULT-REF3 && ' (인)'.
  lv_author = lv_name_text1 && ' (인)'.
  lv_approver = ls_qave-name_text && ' (인)'.

  PERFORM set_cell USING: 30 16 lv_author lv_workbook.   "작성자
*  PERFORM SET_CELL USING: 30 21 LV_REVIEWER LV_WORKBOOK.   "검토자
  PERFORM set_cell USING: 30 26 lv_approver lv_workbook.   "승인자


  "저장
*  CALL METHOD OF LV_WORKBOOK 'SaveAs'
*    EXPORTING
*      #1 = LV_FILE
*      #2 = 1.


*-->> V001 - 20251210  폼속도 저하관련  수정사항
  " 2. 모든 작업이 끝난 후 화면을 켜고 갱신을 허용합니다.
  SET PROPERTY OF lv_application 'ScreenUpdating' = 1. " True
  SET PROPERTY OF lv_application 'VISIBLE' = 1.

  " 3. 사용자에게 제어권 넘김 (선택 사항)
*  CALL METHOD OF lv_application 'Interactive' = 1.

  FREE OBJECT: lv_workbook, lv_application. " 메모리 해제
*--<< V001 - 20251210  폼속도 저하관련  수정사항

ENDFORM.
*&---------------------------------------------------------------------*
*& Form EXCEL_C
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_ZCCAT0011
*&---------------------------------------------------------------------*
FORM excel_c  USING    ls_zccat0011 TYPE zccat0011.
  DATA:
    lt_doc_table      LIKE w3mime OCCURS 0,
    lv_doc_size       TYPE i,
    lv_doc_type(80)   VALUE soi_doctype_excel_sheet,
    lv_doc_format(80) TYPE c,
    lv_maktx          TYPE makt-maktx,
    lv_budat          TYPE mkpf-budat,
    lt_qamv           TYPE TABLE OF qamv,
    ls_qamv           TYPE qamv,
    lv_item           TYPE char40,
    lv_criteria       TYPE char40,
    lv_result         TYPE char40,
    lv_qpmethod       TYPE char40,
    lt_lines          TYPE TABLE OF tline,
    lv_longtext(150)  TYPE c,
    lv_judgment       TYPE char40,
    lv_datum          TYPE char10,
    lv_name_text      TYPE ad_namtext,
    lv_name_text1     TYPE ad_namtext,
    lv_author         TYPE char20,
    lv_reviewer       TYPE char20,
    lv_approver       TYPE char20,
    lv_mseh           TYPE mseh6.
  DATA:
    lv_application TYPE ole2_object,
    lv_workbook    TYPE ole2_object,
    lv_cells       TYPE ole2_object,
    lv_awbk        TYPE ole2_object.
  DATA: lv_char_n(16) TYPE c, "하한 변환용
        lv_char_b(16) TYPE c, "상한 변환용
        lv_char(16)   TYPE c, "결과 변환용
        lv_row        TYPE i VALUE 12,
        lv_name       TYPE thead-tdname.
  DATA : ls_wwwdata TYPE wwwdatatab,
         lv_file    TYPE rlgrap-filename,
         lv_string  TYPE string.

*SMW0 양식 불러오기
  CALL FUNCTION 'SAP_OI_LOAD_MIME_DATA'
    EXPORTING
      object_id        = 'ZCQM007_C'
    IMPORTING
      data_size        = lv_doc_size
      document_format  = lv_doc_format
      document_type    = lv_doc_type
    TABLES
      data_table       = lt_doc_table
    EXCEPTIONS
      object_not_found = 1
      internal_error   = 2
      OTHERS           = 3.

  SELECT SINGLE * INTO CORRESPONDING FIELDS OF ls_wwwdata
      FROM wwwdata
      WHERE objid = 'ZCQM007_C'.  "저장한 파일명

  lv_file = p_fname && '\검사성적서3 ' && '_' && p_qplos  && |.xls|.

  "다운로드
  CALL FUNCTION 'WS_DOWNLOAD'
    EXPORTING
      filename         = lv_file "'test.xls'"
      filetype         = 'BIN'
      bin_filesize     = lv_doc_size
    TABLES
      data_tab         = lt_doc_table
    EXCEPTIONS
      file_open_error  = 1
      file_write_error = 2
      invalid_filesize = 3
      invalid_type     = 5
      no_batch         = 6
      unknown_error    = 7.

  "자재내역
  SELECT SINGLE maktx
    FROM makt
    INTO @lv_maktx
    WHERE matnr = @gs_qals-matnr
        AND spras = 3.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
    EXPORTING
      input  = gs_qals-matnr
    IMPORTING
      output = gs_qals-matnr.

  "제조일자, 샘플채취일자
  SELECT SINGLE MAX( b~budat )
    FROM qamb AS a INNER JOIN mkpf AS b ON a~mblnr = b~mblnr
    INTO @lv_budat
    WHERE a~prueflos = @gs_qals-prueflos
       AND a~typ IN ( '1' , '2' ).

  "시험일자
*  SELECT SINGLE MAX( PRUEFDATUB )
*    FROM QAMR
*    INTO @DATA(LV_PRUEFDATUB)
*    WHERE PRUEFLOS = @GS_QALS-PRUEFLOS
*        AND SATZSTATUS  = 5.
*  LV_DATUM = LV_PRUEFDATUB.
*  LV_DATUM = LV_DATUM+0(4) && |-| && LV_DATUM+4(2) && |-| && LV_DATUM+6(2).


  "제조량
  IF gs_qals-mengeneinh = 'G'.
    DATA:lv_out TYPE qals-lmengeist.
    CALL FUNCTION 'UNIT_CONVERSION_SIMPLE'
      EXPORTING
        input                = gs_qals-lmengeist
        no_type_check        = 'X'
*       ROUND_SIGN           = ' '
        unit_in              = gs_qals-mengeneinh " 'G'
        unit_out             = 'KG'
      IMPORTING
*       ADD_CONST            =
*       DECIMALS             =
*       DENOMINATOR          =
*       NUMERATOR            =
        output               = lv_out
      EXCEPTIONS
        conversion_not_found = 1
        division_by_zero     = 2
        input_invalid        = 3
        output_invalid       = 4
        overflow             = 5
        type_invalid         = 6
        units_missing        = 7
        unit_in_not_found    = 8
        unit_out_not_found   = 9
        OTHERS               = 10.

    gs_qals-lmengeist = lv_out.
  ENDIF.

  SELECT *
    FROM qamv
    INTO CORRESPONDING FIELDS OF TABLE @lt_qamv
    WHERE prueflos = @gs_qals-prueflos.

  "OBJECT 생성
  CREATE OBJECT lv_application 'EXCEL.APPLICATION'.

*  P_FNAME = LV_FILE.

  CALL METHOD OF lv_application 'WORKBOOKS' = lv_workbook.
  CALL METHOD OF lv_workbook 'OPEN'
    EXPORTING
      #1 = lv_file.

*>> V001 - 20251210  폼속도 저하관련  수정사항
  " 1. 먼저 엑셀을 숨기고, 화면 갱신을 끕니다.
*  SET PROPERTY OF lv_application 'VISIBLE' = 1. "0 화면 미오픈 1화면 오픈
  SET PROPERTY OF lv_application 'VISIBLE' = 0. "0 화면 미오픈 1화면 오픈
  SET PROPERTY OF lv_application 'ScreenUpdating' = 0. " False
*--<<   V001 - 20251210  폼속도 저하관련  수정사항

  " Sheet 활성.
  GET PROPERTY OF lv_application 'ACTIVESHEET' = lv_workbook.

  "Cell 선택 입력
*  PERFORM SET_CELL USING: 1 1 LS_ZCCAT0011-REF2 LV_WORKBOOK. "
  PERFORM set_cell USING: 4 3 gs_qals-matnr lv_workbook. "자재코드
  PERFORM set_cell USING: 4 10 gs_qals-prueflos lv_workbook. "검사로트
*  PERFORM set_cell USING: 4 3 ' ' lv_workbook. "자재코드 임시
*  PERFORM set_cell USING: 4 10 ' ' lv_workbook. "검사로트 임시
  PERFORM set_cell USING: 5 3 lv_maktx lv_workbook. "벌크제품명
  PERFORM set_cell USING: 7 3 gs_qals-charg lv_workbook. "제조번호
  PERFORM set_cell USING: 8 3 gs_qals-lmengeist lv_workbook. "제조량
  PERFORM set_cell USING: 8 6 ls_zccat0011-ref2 lv_workbook. "시험의뢰부서
*    PERFORM SET_CELL USING: 1 1 LS_ZCCAT0011-REF2 LV_WORKBOOK. "샘플채취자
  PERFORM set_cell USING: 9 3 lv_budat lv_workbook. "샘플채취일자
  PERFORM set_cell USING: 9 6 ls_zccat0011-ref3 lv_workbook. "채취방법
  PERFORM set_cell USING: 9 10 ls_zccat0011-ref4 lv_workbook. "채취장소
  PERFORM set_cell USING: 10 3 ls_zccat0011-ref5 lv_workbook. "샘플채취량
*  PERFORM set_cell USING: 10 10 '품질부서책임자' lv_workbook. "시험지시자


  SORT: lt_qamv BY merknr.
  LOOP AT lt_qamv INTO ls_qamv.
    CLEAR: lv_char_n, lv_char_b, lv_char, lv_item, lv_criteria, lv_result, lv_qpmethod, lv_name_text.

    lv_row = lv_row + 1.

    "시험항목
    SPLIT ls_qamv-kurztext AT ':' INTO: DATA(lv_kurztext1) DATA(lv_kurztext2).
    lv_item = lv_kurztext1.

    PERFORM set_cell USING: lv_row 2 lv_item lv_workbook.   "시험항목


    "단위
    SELECT SINGLE mseh6
      FROM t006a
      INTO lv_mseh
      WHERE spras = 3
          AND msehi = ls_qamv-masseinhsw.


    "시험기준
    CASE ls_qamv-steuerkz+0(5).
      WHEN '  X  '. "정성 C0
        IF lv_kurztext2 IS INITIAL.
          lv_criteria = ls_qamv-kurztext.
        ELSE.
          lv_criteria = lv_kurztext2.
        ENDIF.
      WHEN 'XX XX'. "정량 C1 양쪽
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.

        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        IF ls_qamv-masseinhsw IS INITIAL.
          lv_criteria = lv_char_n && | ~ | && lv_char_b .
        ELSE.
          lv_criteria = lv_char_n && | ~ | && lv_char_b && |(| && lv_mseh && |)| .
        ENDIF.

      WHEN 'XX  X'. "정량 C2 하한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.
        lv_criteria = lv_char_n && | | && lv_mseh && | 이상| .

      WHEN 'XX X '. "정량 C3 상한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        lv_criteria = lv_char_b && | | && lv_mseh && | 이하|.

    ENDCASE.

    IF ls_qamv-dummy20 IS NOT INITIAL.
      CONCATENATE lv_criteria ls_qamv-dummy20 INTO lv_criteria SEPARATED BY ` / `.
    ENDIF.


    PERFORM set_cell USING: lv_row 3 lv_criteria lv_workbook.   "시험기준

    "시험방법
    IF ls_qamv-pmethode IS NOT INITIAL.
      SELECT SINGLE dummy40
        FROM qmtb
        INTO @lv_qpmethod
        WHERE pmtnr = @ls_qamv-pmethode
            AND werks = @ls_qamv-qmtb_werks
            AND version = @ls_qamv-pmtversion.
    ELSE.
*      LV_QPMETHOD = '자사 시험 규정'.
    ENDIF.

    PERFORM set_cell USING: lv_row 5 lv_qpmethod lv_workbook.   "시험방법

    "시험결과
    CASE ls_qamv-katab1.
      WHEN 'X'. "정성
        SELECT SINGLE b~kurztext
          FROM qamr AS a INNER JOIN
                  qpct AS b ON a~gruppe1 = b~codegruppe AND a~code1 = b~code AND a~version1 = b~version AND b~sprache = @sy-langu
          INTO @lv_result
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.

      WHEN ' '. "정량

        SELECT SINGLE mittelwert
          FROM qamr
          INTO @DATA(lv_mittelwert)
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.
        IF sy-subrc IS INITIAL.
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = lv_mittelwert
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char.
          lv_result = lv_char.
          CONDENSE lv_result NO-GAPS.
        ENDIF.
    ENDCASE.

    PERFORM set_cell USING: lv_row 6 lv_result lv_workbook.   "시험결과

    "시험자
    SELECT SINGLE c~name_text
      FROM qamr AS a INNER JOIN
               usr21 AS b ON a~pruefer = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
      INTO @lv_name_text
      WHERE prueflos = @ls_qamv-prueflos
          AND merknr = @ls_qamv-merknr.

    PERFORM set_cell USING: lv_row 8 lv_name_text lv_workbook.   "시험자

    AT FIRST.
      lv_name_text1 = lv_name_text. "샘플채취자
    ENDAT.

  ENDLOOP.


  PERFORM set_cell USING: 8 10 lv_name_text1 lv_workbook.   "샘플채취자

  "UD LONG TEXT
  CLEAR: lt_lines, lv_longtext, lv_datum.

  lv_name = sy-mandt && ls_qamv-prueflos && |L| .

  CALL FUNCTION 'READ_TEXT'
    EXPORTING
      client                  = sy-mandt
      id                      = 'QAVE'
      language                = sy-langu
      name                    = lv_name
      object                  = 'QPRUEFLOS'
*     ARCHIVE_HANDLE          = 0
*     LOCAL_CAT               = ' '
* IMPORTING
*     HEADER                  =
*     OLD_LINE_COUNTER        =
    TABLES
      lines                   = lt_lines
    EXCEPTIONS
      id                      = 1
      language                = 2
      name                    = 3
      not_found               = 4
      object                  = 5
      reference_check         = 6
      wrong_access_to_archive = 7
      OTHERS                  = 8.

  LOOP AT lt_lines INTO DATA(ls_lines).
    lv_longtext = lv_longtext && ls_lines-tdline.
  ENDLOOP.

  PERFORM set_cell USING: 30 3 lv_longtext lv_workbook.   "UD LONG TEXT


  "판정 연월일
  SELECT SINGLE a~vaedatum, a~vdatum, a~vname, c~name_text
    FROM qave AS a LEFT OUTER JOIN
               usr21 AS b ON a~vname = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
    INTO @DATA(ls_qave)
    WHERE prueflos = @ls_qamv-prueflos.

  IF ls_qave-vaedatum IS NOT INITIAL.
    lv_datum = ls_qave-vaedatum.
  ELSE.
    lv_datum = ls_qave-vdatum.
  ENDIF.

  lv_datum = lv_datum+0(4) && |-| && lv_datum+4(2) && |-| && lv_datum+6(2).

  PERFORM set_cell USING: 32 9 lv_datum lv_workbook.   "판정 연월일

  lv_author = lv_name_text1 && ' (인)'.
  lv_approver = ls_qave-name_text && ' (인)'.

  PERFORM set_cell USING: 32 1 lv_author lv_workbook.   "작성자
*  PERFORM SET_CELL USING: 32 4 LV_REVIEWER LV_WORKBOOK.   "검토자
  PERFORM set_cell USING: 32 6 lv_approver lv_workbook.   "승인자

  "최종판정
  CLEAR: lv_judgment.
  SELECT SINGLE kurztext
    FROM qave AS a INNER JOIN qpct AS b ON a~vcodegrp = b~codegruppe AND a~vcode = b~code
    INTO @lv_judgment
    WHERE a~prueflos = @ls_qamv-prueflos
        AND b~katalogart = '3'
        AND sprache = @sy-langu.

  PERFORM set_cell USING: 32 11 lv_judgment lv_workbook.   "최종판정


*-->> V001 - 20251210  폼속도 저하관련  수정사항
  " 2. 모든 작업이 끝난 후 화면을 켜고 갱신을 허용합니다.
  SET PROPERTY OF lv_application 'ScreenUpdating' = 1. " True
  SET PROPERTY OF lv_application 'VISIBLE' = 1.

  " 3. 사용자에게 제어권 넘김 (선택 사항)
*  CALL METHOD OF lv_application 'Interactive' = 1.

  FREE OBJECT: lv_workbook, lv_application. " 메모리 해제
*--<< V001 - 20251210  폼속도 저하관련  수정사항
ENDFORM.
*&---------------------------------------------------------------------*
*& Form EXCEL_D
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_ZCCAT0011
*&---------------------------------------------------------------------*
FORM excel_d  USING    ls_zccat0011 TYPE zccat0011.
  DATA:
    lt_doc_table      LIKE w3mime OCCURS 0,
    lv_doc_size       TYPE i,
    lv_doc_type(80)   VALUE soi_doctype_excel_sheet,
    lv_doc_format(80) TYPE c,
    lv_maktx          TYPE makt-maktx,
    lv_kunnr          TYPE kna1-kunnr,
    lv_name1          TYPE kna1-name1,
    lv_lmenge01       TYPE qals-lmenge01,
    lv_mengeneinh     TYPE qals-mengeneinh,
    lv_budat          TYPE mkpf-budat,
    lv_package        TYPE char20,
    lt_qamv           TYPE TABLE OF qamv,
    ls_qamv           TYPE qamv,
    lv_item           TYPE char40,
    lv_criteria       TYPE char40,
    lv_result         TYPE char40,
    lv_qpmethod       TYPE char40,
    lt_lines          TYPE TABLE OF tline,
    lv_longtext(150)  TYPE c,
    lv_judgment       TYPE char40,
    lv_datum          TYPE char10,
    lv_name_text      TYPE ad_namtext,
    lv_name_text1     TYPE ad_namtext,
    lv_author         TYPE char20,
    lv_reviewer       TYPE char20,
    lv_approver       TYPE char20,
    lv_mseh           TYPE mseh6.
  DATA:
    lv_application TYPE ole2_object,
    lv_workbook    TYPE ole2_object,
    lv_cells       TYPE ole2_object,
    lv_awbk        TYPE ole2_object.
  DATA: lv_char_n(16) TYPE c, "하한 변환용
        lv_char_b(16) TYPE c, "상한 변환용
        lv_char(16)   TYPE c, "결과 변환용
        lv_row        TYPE i VALUE 14,
        lv_name       TYPE thead-tdname.
  DATA : ls_wwwdata TYPE wwwdatatab,
         lv_file    TYPE rlgrap-filename,
         lv_string  TYPE string.

*SMW0 양식 불러오기
  CALL FUNCTION 'SAP_OI_LOAD_MIME_DATA'
    EXPORTING
      object_id        = 'ZCQM008_D'
    IMPORTING
      data_size        = lv_doc_size
      document_format  = lv_doc_format
      document_type    = lv_doc_type
    TABLES
      data_table       = lt_doc_table
    EXCEPTIONS
      object_not_found = 1
      internal_error   = 2
      OTHERS           = 3.

  SELECT SINGLE * INTO CORRESPONDING FIELDS OF ls_wwwdata
      FROM wwwdata
      WHERE objid = 'ZCQM008_D'.  "저장한 파일명

  lv_file = p_fname && '\검사성적서4 ' && '_' && p_qplos  && |.xls|.

  "다운로드
  CALL FUNCTION 'WS_DOWNLOAD'
    EXPORTING
      filename         = lv_file "'test.xls'"
      filetype         = 'BIN'
      bin_filesize     = lv_doc_size
    TABLES
      data_tab         = lt_doc_table
    EXCEPTIONS
      file_open_error  = 1
      file_write_error = 2
      invalid_filesize = 3
      invalid_type     = 5
      no_batch         = 6
      unknown_error    = 7.

  "자재내역
  SELECT SINGLE maktx
    FROM makt
    INTO @lv_maktx
    WHERE matnr = @gs_qals-matnr
        AND spras = 3.

  "고객사
  lv_kunnr =   gs_qals-matnr+1(5).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_kunnr
    IMPORTING
      output = lv_kunnr.

  SELECT SINGLE name1
    FROM kna1
    INTO @lv_name1
    WHERE kunnr = @lv_kunnr.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
    EXPORTING
      input  = gs_qals-matnr
    IMPORTING
      output = gs_qals-matnr.

  "벌크 제조량

*>> V002 - 20251211  벌크 제조량 구하기
**>> old
*  SELECT SINGLE lmenge01, mengeneinh
*    FROM mseg AS a INNER JOIN
*             mara AS b ON a~matnr = b~matnr INNER JOIN
*            qals AS c ON a~matnr = c~matnr AND a~charg = c~charg
*    INTO ( @lv_lmenge01, @lv_mengeneinh )
*    WHERE a~aufnr = @gs_qals-aufnr
*        AND a~bwart = '261'
*        AND b~mtart IN ( 'ZCR2', 'ZCU3'  ) "'ZCR2' (반제품/벌크) 또는 'ZCU3' (수탁 반제품) 일 것
*        AND c~art = '04E'
*        AND c~stat35 = 'X'.
**<<

**   1) 벌크자재 확인  ,  배치번호(변경없음
*  "벌크 자재  코드
  DATA : l_matnr(10) ,
         lv_PRUEFLOS TYPE   qals-prueflos .  .
  DATA : BEGIN OF  ls_menge   ,
           matnr LIKE   mch1-matnr,
           charg LIKE   mch1-charg,
         END OF  ls_menge   .


  CLEAR : l_matnr  ,  lv_PRUEFLOS  , ls_menge.
*
  l_matnr =  |{ gs_QALS-matnr+0(9) }% |  .

  SELECT SINGLE  a~matnr , b~charg
    INTO  @ls_menge
    FROM mara AS a  INNER JOIN  mch1 AS b ON b~matnr  =  a~matnr
      WHERE a~matnr  LIKE @l_matnr
        AND a~matkl  = 'ZC0210'
        AND b~charg  = @gs_QALS-charg  .

  SELECT SINGLE c~lmenge01  ,  c~mengeneinh ,  c~PRUEFLOS     "단위 하나라고 가정
    FROM mara AS b
    INNER JOIN qals AS c
      ON b~matnr = c~matnr
    INTO (@lv_lmenge01, @lv_mengeneinh ,  @lv_PRUEFLOS )
    WHERE b~matnr   = @ls_menge-matnr
      AND c~charg   = @ls_menge-charg
      AND c~art     = '04E'
      AND c~stat35  = 'X'.

*---    1) 해당 반제품 벌크의 파악
*--         (1) 미품의  자재 및 배치번호 확인

*  DATA : l_matnr1 TYPE matnr,
*         l_charg1 TYPE charg_d,
*         l_matnr2 TYPE matnr,
*         l_charg2 TYPE charg_d.
*
*  CLEAR :   l_matnr1 , l_matnr2 , l_charg1 ,  l_charg2 .
*
*  "( 완제품 포장 오더번호)
*  SELECT SINGLE  aufnr
*    INTO  @DATA(l_aufnr1)
*    FROM  aufm
*   WHERE bwart = '101'
*     AND matnr  =  @gs_QALS-matnr
*     AND charg   = @gs_QALS-charg
*     AND werks   = @gs_QALS-werk .
**
**--       (2)테이블 AUFM (오더에 대한 자재이동) 에서 자재 및  배치번호 확인
*  "(단 자재는 자재그룹이 "미품" 일 것   (MARA-MATKL = 'ZC0200'' 미품 일 것
*
*  SELECT SINGLE  a~matnr ,  a~charg
*    INTO  ( @l_matnr1 , @l_charg1 )
*    FROM  aufm AS a
*    INNER JOIN  mara AS b  ON a~matnr  =  b~matnr
*   WHERE a~bwart = '261'
*     AND a~werks   = @gs_QALS-werk
*     AND a~aufnr  = @l_aufnr1
*    AND  b~matkl =  'ZC0200' .   " 미품일것
*
**--         (2) 벌크의  자재 및 배치번호 확인
*
*  "( 미품충전 오더번호)
*  SELECT SINGLE aufnr
*    INTO  @DATA(l_aufnr2)
*    FROM  aufm
*   WHERE bwart = '101'
*     AND matnr  =  @l_matnr1
*     AND charg   = @l_charg1
*     AND werks   = @gs_QALS-werk .
*
**--       (2)테이블 AUFM (오더에 대한 자재이동) 에서 자재 및  배치번호 확인
*  "(단 자재는 자재그룹이 "벌크" 일 것   (MARA-MATKL = 'ZC0210' )
*
*  " (벌크의  자재번호 및 배치번호 학인)
*  SELECT SINGLE a~matnr ,  a~charg
*    INTO  ( @l_matnr2 , @l_charg2 )
*    FROM  aufm AS a
*    INNER JOIN  mara AS b  ON a~matnr  =  b~matnr
*   WHERE a~bwart = '261'
*     AND a~werks   = @gs_QALS-werk
*     AND a~aufnr  = @l_aufnr2
*    AND  b~matkl =  'ZC0210' .   " 벌크 일것
*
*  SELECT SINGLE c~lmenge01  ,  c~mengeneinh ,  c~prueflos     "단위 하나라고 가정
*    FROM mara AS b
*    INNER JOIN qals AS c
*      ON b~matnr = c~matnr
*    INTO (@lv_lmenge01, @lv_mengeneinh ,  @lv_PRUEFLOS )
*    WHERE b~matnr   = @l_matnr2
*      AND c~charg   = @l_charg2
*      AND c~art     = '04E'
*      AND c~stat35  = 'X'.

*<< V002 - 20251211  벌크 제조량 구하기

  IF lv_mengeneinh = 'G'.
    DATA:lv_out TYPE qals-lmenge01.
    CALL FUNCTION 'UNIT_CONVERSION_SIMPLE'
      EXPORTING
        input                = lv_lmenge01
        no_type_check        = 'X'
*       ROUND_SIGN           = ' '
        unit_in              = lv_mengeneinh " 'G'
        unit_out             = 'KG'
      IMPORTING
*       ADD_CONST            =
*       DECIMALS             =
*       DENOMINATOR          =
*       NUMERATOR            =
        output               = lv_out
      EXCEPTIONS
        conversion_not_found = 1
        division_by_zero     = 2
        input_invalid        = 3
        output_invalid       = 4
        overflow             = 5
        type_invalid         = 6
        units_missing        = 7
        unit_in_not_found    = 8
        unit_out_not_found   = 9
        OTHERS               = 10.

    lv_lmenge01 = lv_out.
  ENDIF.

  "벌크 제품 제조일자
  SELECT SINGLE MAX( b~budat )
    FROM qamb AS a INNER JOIN mkpf AS b ON a~mblnr = b~mblnr
    INTO @lv_budat
*    WHERE a~prueflos = @gs_qals-prueflos
    WHERE a~prueflos = @lv_PRUEFLOS
       AND a~typ IN ( '1' , '2' ).


  "시험지시일자 ,  시험지시일자
  SELECT SINGLE MAX( b~budat )
    FROM qamb AS a INNER JOIN mkpf AS b ON a~mblnr = b~mblnr
    INTO @DATA(lv_budat2)
    WHERE a~prueflos = @gs_qals-prueflos
*    WHERE a~prueflos = @lv_PRUEFLOS
       AND a~typ IN ( '1' , '2' ).

  "포장수량
  DATA: lv_qty_text TYPE c LENGTH 30.

  " 1. 수량을 단위(UNIT)에 맞춰 텍스트로 변환 (T006 설정 반영되어 소수점 정리됨)
  WRITE gs_qals-lmenge01 TO lv_qty_text UNIT gs_qals-mengeneinh.

  " 2. 앞뒤 공백 제거
  CONDENSE lv_qty_text.

  " 3. 최종 문자열 결합
  lv_package = |{ lv_qty_text } { gs_qals-mengeneinh }|.

*  lv_package = gs_qals-lmenge01 && gs_qals-mengeneinh.


  SELECT *
      FROM qamv
      INTO CORRESPONDING FIELDS OF TABLE @lt_qamv
      WHERE prueflos = @gs_qals-prueflos.




  "OBJECT 생성
  CREATE OBJECT lv_application 'EXCEL.APPLICATION'.

*  P_FNAME = LV_FILE.

  CALL METHOD OF lv_application 'WORKBOOKS' = lv_workbook.
  CALL METHOD OF lv_workbook 'OPEN'
    EXPORTING
      #1 = lv_file.
*  SET PROPERTY OF lv_application 'VISIBLE' = 1. "0 화면 미오픈 1화면 오픈

*>> V001 - 20251210  폼속도 저하관련  수정사항
  " 1. 먼저 엑셀을 숨기고, 화면 갱신을 끕니다.
  SET PROPERTY OF lv_application 'VISIBLE' = 0. "0 화면 미오픈 1화면 오픈
  SET PROPERTY OF lv_application 'ScreenUpdating' = 0. " False
*--<<   V001 - 20251210  폼속도 저하관련  수정사항

  " Sheet 활성.
  GET PROPERTY OF lv_application 'ACTIVESHEET' = lv_workbook.
  "Cell 선택 입력
*  PERFORM SET_CELL USING: 1 1 LS_ZCCAT0011-REF2 LV_WORKBOOK. "
  PERFORM set_cell USING: 4 3 gs_qals-matnr lv_workbook. "자재코드
  PERFORM set_cell USING: 4 7 gs_qals-prueflos lv_workbook. "검사로트
*  PERFORM set_cell USING: 4 3 ' ' lv_workbook. "자재코드 임시
*  PERFORM set_cell USING: 4 7 ' ' lv_workbook. "검사로트 임시
  PERFORM set_cell USING: 5 3 lv_maktx lv_workbook. "제품명
  PERFORM set_cell USING: 5 10 lv_name1 lv_workbook. "고객사
  PERFORM set_cell USING: 7 10 lv_budat2 lv_workbook. " 시험일자
  PERFORM set_cell USING: 7 3 gs_qals-charg lv_workbook. "LOT번호
  PERFORM set_cell USING: 8 3 lv_lmenge01 lv_workbook. "제조량
  PERFORM set_cell USING: 8 10 lv_budat2 lv_workbook. "   시험지시일자
  PERFORM set_cell USING: 9 3 lv_budat lv_workbook. "벌크제품 제조일자
  PERFORM set_cell USING: 9 6 ls_zccat0011-ref2 lv_workbook. "시험의뢰부서
  PERFORM set_cell USING: 9 10 lv_budat2 lv_workbook. "   시험의뢰일자
  PERFORM set_cell USING: 10 3 ls_zccat0011-ref5 lv_workbook. "샘플채취량
  PERFORM set_cell USING: 10 6 ls_zccat0011-ref3 lv_workbook. "채취방법
*  PERFORM set_cell USING: 10 10 '품질부서책임자' lv_workbook. "시험지시자

  " 출력물 수정  v1 20251027  bsg_Dev01
  IF  gs_qals-ktextlos IS NOT INITIAL .
    PERFORM set_cell USING: 11 3 gs_qals-ktextlos lv_workbook. "고객사 제조번호 /  25.10.27 수정
  ELSE.
    PERFORM set_cell USING: 11 3 gs_qals-charg lv_workbook. "고객사 제조번호 /  25.10.27 수정
  ENDIF.
*  PERFORM SET_CELL USING: 11 3 LS_ZCCAT0011-REF4 LV_WORKBOOK. "샘플채취장소
  PERFORM set_cell USING: 11 6 gs_qals-enstehdat lv_workbook. "포장일자
  PERFORM set_cell USING: 11 10 lv_package lv_workbook. "포장수량

  SORT: lt_qamv BY merknr.
  LOOP AT lt_qamv INTO ls_qamv.
    CLEAR: lv_char_n, lv_char_b, lv_char, lv_item, lv_criteria, lv_result, lv_qpmethod, lv_name_text.


    "시험항목
    SPLIT ls_qamv-kurztext AT ':' INTO: DATA(lv_kurztext1) DATA(lv_kurztext2).
    lv_item = lv_kurztext1.


    "단위
    SELECT SINGLE mseh6
      FROM t006a
      INTO lv_mseh
      WHERE spras = 3
          AND msehi = ls_qamv-masseinhsw.


    "시험기준
    IF ls_qamv-verwmerkm+0(2) = 'C3'.
      SELECT SINGLE dummy40
        FROM qpmk
        INTO @lv_criteria
        WHERE zaehler = @ls_qamv-qpmk_werks
            AND mkmnr = @ls_qamv-verwmerkm
            AND version = @ls_qamv-mkversion.

    ELSE.
      CASE ls_qamv-steuerkz+0(5).
        WHEN '  X  '. "정성 C0
          IF lv_kurztext2 IS INITIAL.
            lv_criteria = ls_qamv-kurztext.
          ELSE.
            lv_criteria = lv_kurztext2.
          ENDIF.
        WHEN 'XX XX'. "정량 C1 양쪽
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = ls_qamv-toleranzun
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char_n.
          CONDENSE lv_char_n NO-GAPS.

          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = ls_qamv-toleranzob
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char_b.
          CONDENSE lv_char_b NO-GAPS.
          IF ls_qamv-masseinhsw IS INITIAL.
            lv_criteria = lv_char_n && | ~ | && lv_char_b .
          ELSE.
            lv_criteria = lv_char_n && | ~ | && lv_char_b && |(| && lv_mseh && |)| .
          ENDIF.

        WHEN 'XX  X'. "정량 C2 하한
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = ls_qamv-toleranzun
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char_n.
          CONDENSE lv_char_n NO-GAPS.
          lv_criteria = lv_char_n && | | && lv_mseh && | 이상| .

        WHEN 'XX X '. "정량 C3 상한
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = ls_qamv-toleranzob
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char_b.
          CONDENSE lv_char_b NO-GAPS.
          lv_criteria = lv_char_b && | | && lv_mseh && | 이하|.

      ENDCASE.
    ENDIF.

    IF ls_qamv-dummy20 IS NOT INITIAL.
      CONCATENATE lv_criteria ls_qamv-dummy20 INTO lv_criteria SEPARATED BY ` / `.
    ENDIF.

    "시험방법
    IF ls_qamv-pmethode IS NOT INITIAL.
      SELECT SINGLE dummy40
        FROM qmtb
        INTO @lv_qpmethod
        WHERE pmtnr = @ls_qamv-pmethode
            AND werks = @ls_qamv-qmtb_werks
            AND version = @ls_qamv-pmtversion.
    ELSE.
*      LV_QPMETHOD = '자사 시험 규정'.
    ENDIF.

    "시험결과
    CASE ls_qamv-katab1.
      WHEN 'X'. "정성
        SELECT SINGLE b~kurztext
          FROM qamr AS a INNER JOIN
                  qpct AS b ON a~gruppe1 = b~codegruppe AND a~code1 = b~code AND a~version1 = b~version AND b~sprache = @sy-langu
          INTO @lv_result
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.

      WHEN ' '. "정량

        SELECT SINGLE mittelwert
          FROM qamr
          INTO @DATA(lv_mittelwert)
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.
        IF sy-subrc IS INITIAL.
          CALL FUNCTION 'FLTP_CHAR_CONVERSION'
            EXPORTING
              decim = ls_qamv-stellen
*             EXPON = 0
              input = lv_mittelwert
*             IVALU = ' '
*             MASKN = ' '
            IMPORTING
              flstr = lv_char.
          lv_result = lv_char.
          CONDENSE lv_result NO-GAPS.
        ENDIF.
    ENDCASE.


    "시험자
    SELECT SINGLE c~name_text
      FROM qamr AS a INNER JOIN
               usr21 AS b ON a~pruefer = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
      INTO @lv_name_text
      WHERE prueflos = @ls_qamv-prueflos
          AND merknr = @ls_qamv-merknr.

    IF lv_result IS INITIAL AND ls_qamv-verwmerkm+0(2) = 'C4'.
      CONTINUE.
    ENDIF.

    PERFORM set_cell USING: lv_row 2 lv_item lv_workbook.   "시험항목
    PERFORM set_cell USING: lv_row 3 lv_criteria lv_workbook.   "시험기준
    PERFORM set_cell USING: lv_row 6 lv_qpmethod lv_workbook.   "시험방법
    PERFORM set_cell USING: lv_row 7 lv_result lv_workbook.   "시험결과
    PERFORM set_cell USING: lv_row 9 lv_name_text lv_workbook.   "시험자

    AT FIRST.
      lv_name_text1 = lv_name_text. "샘플채취자
    ENDAT.

    lv_row = lv_row + 1.

  ENDLOOP.

  PERFORM set_cell USING: 8 6 lv_name_text1 lv_workbook.   "샘플채취자

  "UD LONG TEXT
  CLEAR: lt_lines, lv_longtext, lv_datum.

  lv_name = sy-mandt && ls_qamv-prueflos && |L| .

  CALL FUNCTION 'READ_TEXT'
    EXPORTING
      client                  = sy-mandt
      id                      = 'QAVE'
      language                = sy-langu
      name                    = lv_name
      object                  = 'QPRUEFLOS'
*     ARCHIVE_HANDLE          = 0
*     LOCAL_CAT               = ' '
* IMPORTING
*     HEADER                  =
*     OLD_LINE_COUNTER        =
    TABLES
      lines                   = lt_lines
    EXCEPTIONS
      id                      = 1
      language                = 2
      name                    = 3
      not_found               = 4
      object                  = 5
      reference_check         = 6
      wrong_access_to_archive = 7
      OTHERS                  = 8.

  LOOP AT lt_lines INTO DATA(ls_lines).
    lv_longtext = lv_longtext && ls_lines-tdline.
  ENDLOOP.

  PERFORM set_cell USING: 41 3 lv_longtext lv_workbook.   "UD LONG TEXT

  "판정 연월일
  SELECT SINGLE a~vaedatum, a~vdatum, a~vname, c~name_text
    FROM qave AS a LEFT OUTER JOIN
               usr21 AS b ON a~vname = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
    INTO @DATA(ls_qave)
    WHERE prueflos = @ls_qamv-prueflos.

  IF ls_qave-vaedatum IS NOT INITIAL.
    lv_datum = ls_qave-vaedatum.
  ELSE.
    lv_datum = ls_qave-vdatum.
  ENDIF.

  lv_datum = lv_datum+0(4) && |-| && lv_datum+4(2) && |-| && lv_datum+6(2).

  PERFORM set_cell USING: 43 9 lv_datum lv_workbook.   "판정 연월일

  lv_author = lv_name_text1 && ' (인)'.
  lv_approver = ls_qave-name_text && ' (인)'.

  PERFORM set_cell USING: 43 1 lv_author lv_workbook.   "작성자
*  PERFORM SET_CELL USING: 43 4 LV_REVIEWER LV_WORKBOOK.   "검토자
  PERFORM set_cell USING: 43 6 lv_approver lv_workbook.   "승인자

  "최종판정
  CLEAR: lv_judgment.
  SELECT SINGLE kurztext
    FROM qave AS a INNER JOIN qpct AS b ON a~vcodegrp = b~codegruppe AND a~vcode = b~code
    INTO @lv_judgment
    WHERE a~prueflos = @ls_qamv-prueflos
        AND b~katalogart = '3'
        AND sprache = @sy-langu.

  PERFORM set_cell USING: 43 11 lv_judgment lv_workbook.   "최종판정

*  "저장
*  CALL METHOD OF LV_WORKBOOK 'SaveAs'
*    EXPORTING
*      #1 = LV_FILE
*      #2 = 1.


*-->> V001 - 20251210  폼속도 저하관련  수정사항
  " 2. 모든 작업이 끝난 후 화면을 켜고 갱신을 허용합니다.
  SET PROPERTY OF lv_application 'ScreenUpdating' = 1. " True
  SET PROPERTY OF lv_application 'VISIBLE' = 1.

  " 3. 사용자에게 제어권 넘김 (선택 사항)
*  CALL METHOD OF lv_application 'Interactive' = 1.

  FREE OBJECT: lv_workbook, lv_application. " 메모리 해제
*--<< V001 - 20251210  폼속도 저하관련  수정사항

ENDFORM.
*&---------------------------------------------------------------------*
*& Form EXCEL_B
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_ZCCAT0011
*&---------------------------------------------------------------------*
FORM excel_b  USING    ls_zccat0011 TYPE zccat0011.
  DATA:
    lt_doc_table      LIKE w3mime OCCURS 0,
    lv_doc_size       TYPE i,
    lv_doc_type(80)   VALUE soi_doctype_excel_sheet,
    lv_doc_format(80) TYPE c,
    lv_maktx          TYPE makt-maktx,
    lv_kunnr          TYPE kna1-kunnr,
    lv_name1          TYPE kna1-name1,
    lv_trunc          TYPE p,
    lv_lmenge         TYPE char20,
    lv_mengeneinh     TYPE qals-mengeneinh,
    lv_budat          TYPE mkpf-budat,
    lv_package        TYPE char20,
    lt_qamv           TYPE TABLE OF qamv,
    ls_qamv           TYPE qamv,
    lv_item           TYPE char40,
    lv_criteria       TYPE char40,
    lv_result         TYPE char40,
    lv_qpmethod       TYPE char40,
    lt_lines          TYPE TABLE OF tline,
    lv_longtext(150)  TYPE c,
    lv_judgment       TYPE char40,
    lv_datum          TYPE char10,
    lv_name_text      TYPE ad_namtext,
    lv_name_text1     TYPE ad_namtext,
    lv_author         TYPE char20,
    lv_reviewer       TYPE char20,
    lv_approver       TYPE char20,
    lv_mseh           TYPE mseh6,
    lv_sample         TYPE char20,
    lv_lot            TYPE char6.
  DATA:
    lv_application TYPE ole2_object,
    lv_workbook    TYPE ole2_object,
    lv_cells       TYPE ole2_object,
    lv_awbk        TYPE ole2_object.
  DATA: lv_char_n(16) TYPE c, "하한 변환용
        lv_char_b(16) TYPE c, "상한 변환용
        lv_char(16)   TYPE c, "결과 변환용
        lv_row        TYPE i VALUE 13,
        lv_name       TYPE thead-tdname.
  DATA : ls_wwwdata TYPE wwwdatatab,
         lv_file    TYPE rlgrap-filename,
         lv_string  TYPE string.

*SMW0 양식 불러오기
  CALL FUNCTION 'SAP_OI_LOAD_MIME_DATA'
    EXPORTING
      object_id        = 'ZCQM010_B'
    IMPORTING
      data_size        = lv_doc_size
      document_format  = lv_doc_format
      document_type    = lv_doc_type
    TABLES
      data_table       = lt_doc_table
    EXCEPTIONS
      object_not_found = 1
      internal_error   = 2
      OTHERS           = 3.

  SELECT SINGLE * INTO CORRESPONDING FIELDS OF ls_wwwdata
      FROM wwwdata
      WHERE objid = 'ZCQM010_B'.  "저장한 파일명

  lv_file = p_fname && '\검사성적서2 ' && '_' && p_qplos  && |.xls|.

  "다운로드
  CALL FUNCTION 'WS_DOWNLOAD'
    EXPORTING
      filename         = lv_file "'test.xls'"
      filetype         = 'BIN'
      bin_filesize     = lv_doc_size
    TABLES
      data_tab         = lt_doc_table
    EXCEPTIONS
      file_open_error  = 1
      file_write_error = 2
      invalid_filesize = 3
      invalid_type     = 5
      no_batch         = 6
      unknown_error    = 7.

  "자재내역
  SELECT SINGLE maktx
    FROM makt
    INTO @lv_maktx
    WHERE matnr = @gs_qals-matnr
        AND spras = 3.

  "공급업체
  IF gs_qals-herkunft = '01'.
    SELECT SINGLE name1
      FROM lfa1
      INTO @lv_name1
      WHERE lifnr = @gs_qals-lifnr.

  ELSEIF gs_qals-herkunft = '05'.
    lv_kunnr =   gs_qals-matnr+1(5).
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_kunnr
      IMPORTING
        output = lv_kunnr.

    SELECT SINGLE name1
      FROM kna1
      INTO @lv_name1
      WHERE kunnr = @lv_kunnr.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
    EXPORTING
      input  = gs_qals-matnr
    IMPORTING
      output = gs_qals-matnr.
  "입고량
  lv_trunc = trunc( gs_qals-lmengeist ). "소수점자리수 제거
  lv_lmenge = lv_trunc && ' EA'.

  SELECT *
      FROM qamv
      INTO CORRESPONDING FIELDS OF TABLE @lt_qamv
      WHERE prueflos = @gs_qals-prueflos.

  "Lot No
  lv_lot = sy-datum+2(6).


  "검사로트 0빼기
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
    EXPORTING
      input  = gs_qals-prueflos
    IMPORTING
      output = gs_qals-prueflos.

  "검체 채취량
  lv_trunc = trunc( gs_qals-gesstichpr ). "소수점자리수 제거
  lv_sample = lv_trunc && ` ` && gs_qals-einhprobe.


  "OBJECT 생성
  CREATE OBJECT lv_application 'EXCEL.APPLICATION'.

*  P_FNAME = LV_FILE.

  CALL METHOD OF lv_application 'WORKBOOKS' = lv_workbook.
  CALL METHOD OF lv_workbook 'OPEN'
    EXPORTING
      #1 = lv_file.

*>> V001 - 20251210  폼속도 저하관련  수정사항
  " 1. 먼저 엑셀을 숨기고, 화면 갱신을 끕니다.
  SET PROPERTY OF lv_application 'VISIBLE' = 0. "0 화면 미오픈 1화면 오픈
  SET PROPERTY OF lv_application 'ScreenUpdating' = 0. " False
*--<<   V001 - 20251210  폼속도 저하관련  수정사항

*  SET PROPERTY OF lv_application 'VISIBLE' = 1. "0 화면 미오픈 1화면 오픈

  " Sheet 활성.
  GET PROPERTY OF lv_application 'ACTIVESHEET' = lv_workbook.
  "Cell 선택 입력
*  PERFORM SET_CELL USING: 1 1 LS_ZCCAT0011-REF2 LV_WORKBOOK. "
*  PERFORM SET_CELL USING: 3 2 GS_QALS-MATNR LV_WORKBOOK. "자재코드
  PERFORM set_cell USING: 3 2 ' ' lv_workbook. "자재코드 임시
  PERFORM set_cell USING: 4 2 lv_maktx lv_workbook. "제품명
  PERFORM set_cell USING: 5 2 lv_name1 lv_workbook. "고객사
  PERFORM set_cell USING: 5 6 gs_qals-prueflos lv_workbook. "시험번호
  PERFORM set_cell USING: 6 2 lv_lmenge lv_workbook. "입고량
  PERFORM set_cell USING: 6 6 gs_qals-enstehdat lv_workbook. "입고일자
  PERFORM set_cell USING: 7 2 lv_lot lv_workbook. "Lot No
  PERFORM set_cell USING: 7 6 gs_qals-enstehdat lv_workbook. "시험일자
  PERFORM set_cell USING: 8 2 gs_qals-enstehdat lv_workbook. "시험의뢰일자
  PERFORM set_cell USING: 8 6 ls_zccat0011-ref2 lv_workbook. "시험의뢰부서
  PERFORM set_cell USING: 9 2 ls_zccat0011-ref2 lv_workbook. "시험의뢰자
*  PERFORM set_cell USING: 9 6 '품질보증팀 팀장' lv_workbook. "시험지시자
  PERFORM set_cell USING: 10 2 lv_sample lv_workbook. "검체채취량
  PERFORM set_cell USING: 11 6 ls_zccat0011-ref3 lv_workbook. "채취방법


  SORT: lt_qamv BY merknr.
  LOOP AT lt_qamv INTO ls_qamv.
    CLEAR: lv_char_n, lv_char_b, lv_char, lv_item, lv_criteria, lv_result, lv_qpmethod, lv_name_text.

    lv_row = lv_row + 1.

    "검사항목
    SPLIT ls_qamv-kurztext AT ':' INTO: DATA(lv_kurztext1) DATA(lv_kurztext2).
    lv_item = lv_kurztext1.

    PERFORM set_cell USING: lv_row 1 lv_item lv_workbook.   "검사항목


    "단위
    SELECT SINGLE mseh6
      FROM t006a
      INTO lv_mseh
      WHERE spras = 3
          AND msehi = ls_qamv-masseinhsw.


    "기준
    CASE ls_qamv-steuerkz+0(5).
      WHEN '  X  '. "정성 C0
        IF lv_kurztext2 IS INITIAL.
          lv_criteria = ls_qamv-kurztext.
        ELSE.
          lv_criteria = lv_kurztext2.
        ENDIF.
      WHEN 'XX XX'. "정량 C1 양쪽
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.

        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        IF ls_qamv-masseinhsw IS INITIAL.
          lv_criteria = lv_char_n && | ~ | && lv_char_b .
        ELSE.
          lv_criteria = lv_char_n && | ~ | && lv_char_b && |(| && lv_mseh && |)| .
        ENDIF.

      WHEN 'XX  X'. "정량 C2 하한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzun
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_n.
        CONDENSE lv_char_n NO-GAPS.
        lv_criteria = lv_char_n && | | && lv_mseh && | 이상| .

      WHEN 'XX X '. "정량 C3 상한
        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = ls_qamv-toleranzob
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char_b.
        CONDENSE lv_char_b NO-GAPS.
        lv_criteria = lv_char_b && | | && lv_mseh && | 이하|.

    ENDCASE.

    IF ls_qamv-dummy20 IS NOT INITIAL.
      CONCATENATE lv_criteria ls_qamv-dummy20 INTO lv_criteria SEPARATED BY ` / `.
    ENDIF.

    PERFORM set_cell USING: lv_row 2 lv_criteria lv_workbook.   "기준

    "검사표준
    IF ls_qamv-pmethode IS NOT INITIAL.
      SELECT SINGLE dummy40
        FROM qmtb
        INTO @lv_qpmethod
        WHERE pmtnr = @ls_qamv-pmethode
            AND werks = @ls_qamv-qmtb_werks
            AND version = @ls_qamv-pmtversion.
    ELSE.
*      LV_QPMETHOD = '자사 시험 규정'.
    ENDIF.

    PERFORM set_cell USING: lv_row 5 lv_qpmethod lv_workbook.   "검사표준


    "검사기준
    SELECT SINGLE kurztext
      FROM qdsvt
      INTO @lv_qpmethod
      WHERE stichprver = @ls_qamv-stichprver
          AND sprache = @sy-langu.
    SHIFT lv_qpmethod BY 4 PLACES.

    PERFORM set_cell USING: lv_row 6 lv_qpmethod lv_workbook.   "검사기준

    "시험결과
    CASE ls_qamv-katab1.
      WHEN 'X'. "정성
        SELECT SINGLE b~kurztext
          FROM qamr AS a INNER JOIN
                  qpct AS b ON a~gruppe1 = b~codegruppe AND a~code1 = b~code AND a~version1 = b~version AND b~sprache = @sy-langu
          INTO @lv_result
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.

      WHEN ' '. "정량

        SELECT SINGLE mittelwert
          FROM qamr
          INTO @DATA(lv_mittelwert)
          WHERE prueflos = @ls_qamv-prueflos
              AND merknr = @ls_qamv-merknr.

        CALL FUNCTION 'FLTP_CHAR_CONVERSION'
          EXPORTING
            decim = ls_qamv-stellen
*           EXPON = 0
            input = lv_mittelwert
*           IVALU = ' '
*           MASKN = ' '
          IMPORTING
            flstr = lv_char.
        lv_result = lv_char.
        CONDENSE lv_result NO-GAPS.
    ENDCASE.

    PERFORM set_cell USING: lv_row 7 lv_result lv_workbook.   "시험결과

    "시험자
    SELECT SINGLE c~name_text
      FROM qamr AS a INNER JOIN
               usr21 AS b ON a~pruefer = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
      INTO @lv_name_text
      WHERE prueflos = @ls_qamv-prueflos
          AND merknr = @ls_qamv-merknr.

*    PERFORM SET_CELL USING: LV_ROW 9 LV_NAME_TEXT LV_WORKBOOK.   "시험자

    AT FIRST.
      lv_name_text1 = lv_name_text. "검체 채취자
    ENDAT.

  ENDLOOP.

  PERFORM set_cell USING: 10 6 lv_name_text1 lv_workbook.   "검체 채취자
  PERFORM set_cell USING: 11 2 lv_name_text1 lv_workbook.   "시험자

  "UD LONG TEXT
  CLEAR: lt_lines, lv_longtext, lv_datum.

  lv_name = sy-mandt && ls_qamv-prueflos && |L| .

  CALL FUNCTION 'READ_TEXT'
    EXPORTING
      client                  = sy-mandt
      id                      = 'QAVE'
      language                = sy-langu
      name                    = lv_name
      object                  = 'QPRUEFLOS'
*     ARCHIVE_HANDLE          = 0
*     LOCAL_CAT               = ' '
* IMPORTING
*     HEADER                  =
*     OLD_LINE_COUNTER        =
    TABLES
      lines                   = lt_lines
    EXCEPTIONS
      id                      = 1
      language                = 2
      name                    = 3
      not_found               = 4
      object                  = 5
      reference_check         = 6
      wrong_access_to_archive = 7
      OTHERS                  = 8.

  LOOP AT lt_lines INTO DATA(ls_lines).
    lv_longtext = lv_longtext && ls_lines-tdline.
  ENDLOOP.

  PERFORM set_cell USING: 27 1 lv_longtext lv_workbook.   "UD LONG TEXT

  "판정 연월일
  SELECT SINGLE a~vaedatum, a~vdatum, a~vname, c~name_text
    FROM qave AS a LEFT OUTER JOIN
               usr21 AS b ON a~vname = b~bname INNER JOIN
               adrp AS c ON b~persnumber  = c~persnumber
    INTO @DATA(ls_qave)
    WHERE prueflos = @ls_qamv-prueflos.

  IF ls_qave-vaedatum IS NOT INITIAL.
    lv_datum = ls_qave-vaedatum.
  ELSE.
    lv_datum = ls_qave-vdatum.
  ENDIF.

  lv_datum = lv_datum+0(4) && |-| && lv_datum+4(2) && |-| && lv_datum+6(2).

  PERFORM set_cell USING: 30 3 lv_datum lv_workbook.   "판정 연월일

  lv_author = lv_name_text1 && ' (인)'.
  lv_approver = ls_qave-name_text && ' (인)'.

  PERFORM set_cell USING: 30 5 lv_author lv_workbook.   "작성자
*  PERFORM SET_CELL USING: 30 6 LV_REVIEWER LV_WORKBOOK.   "검토자
  PERFORM set_cell USING: 30 7 lv_approver lv_workbook.   "승인자

  "최종판정
  CLEAR: lv_judgment.
  SELECT SINGLE kurztext
    FROM qave AS a INNER JOIN qpct AS b ON a~vcodegrp = b~codegruppe AND a~vcode = b~code
    INTO @lv_judgment
    WHERE a~prueflos = @ls_qamv-prueflos
        AND b~katalogart = '3'
        AND sprache = @sy-langu.

  PERFORM set_cell USING: 30 1 lv_judgment lv_workbook.   "최종판정
*-->> V001 - 20251210  폼속도 저하관련  수정사항
  " 2. 모든 작업이 끝난 후 화면을 켜고 갱신을 허용합니다.
  SET PROPERTY OF lv_application 'ScreenUpdating' = 1. " True
  SET PROPERTY OF lv_application 'VISIBLE' = 1.

  " 3. 사용자에게 제어권 넘김 (선택 사항)
*  CALL METHOD OF lv_application 'Interactive' = 1.

  FREE OBJECT: lv_workbook, lv_application. " 메모리 해제
*--<< V001 - 20251210  폼속도 저하관련  수정사항

ENDFORM.
