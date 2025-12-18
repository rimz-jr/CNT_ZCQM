*&---------------------------------------------------------------------*
*& Include          ZXQEVU11
*&---------------------------------------------------------------------*

*IF I_QALS-WERK = 'CTD1'.
*
*  IF I_QALS-ART = '01A'.
*    IF  I_QALS-MENGENEINH = 'G'.
*      E_SAMPLE_QUANTITY = '40'.
*      E_EXIT_ACTIV = 'X'.
*    ELSEIF  I_QALS-MENGENEINH = 'KG'.
*      E_SAMPLE_QUANTITY = '0.04'.
*      E_EXIT_ACTIV = 'X'.
*    ENDIF.
*
*  ELSEIF  I_QALS-ART = '01C'.
*    E_SAMPLE_QUANTITY =  '3'.
*    E_EXIT_ACTIV = 'X'.
*
*  ELSEIF  I_QALS-ART =  '04E'.
*    E_SAMPLE_QUANTITY =  '0.5'.
*    E_EXIT_ACTIV = 'X'.
**
**  ELSEIF  i_qals-art = '04F'.
**    e_sample_quantity =  '15'.
**    e_exit_activ = 'X'.
*
*  ENDIF.
*
*ENDIF.



IF I_QALS-WERK = 'CTD1'.
  DATA: IV_MATNR  TYPE MARA-MATNR,
        IV_IN_ME  TYPE MARA-MEINS,
        IV_OUT_ME TYPE MARA-MEINS,
        IV_MENGE  TYPE EKPO-MENGE,
        EV_MENGE  TYPE EKPO-MENGE.



  SELECT SINGLE *
    FROM ZCCAT0011
    INTO @DATA(LS_ZCCAT0011)
    WHERE CD_CLASS = 'QM0020'
        AND CD_CODE = @I_QALS-ART
        AND LVORM <> 'X'.

*  IV_MATNR = I_QALS-SELMATNR.
*  IV_IN_ME = LS_ZCCAT0011-REF2.
*  IV_OUT_ME = I_QALS-MENGENEINH.
*  IV_MENGE = LS_ZCCAT0011-REF1.

*  CALL FUNCTION 'MD_CONVERT_MATERIAL_UNIT'
*    EXPORTING
*      I_MATNR  = IV_MATNR
*      I_IN_ME  = IV_IN_ME
*      I_OUT_ME = IV_OUT_ME
*      I_MENGE  = IV_MENGE
*    IMPORTING
*      E_MENGE  = EV_MENGE
*    EXCEPTIONS
*     ERROR_IN_APPLICATION = 1
*     ERROR    = 2
*     OTHERS   = 3
*    .

*  E_SAMPLE_QUANTITY = EV_MENGE.

  IF I_QALS-MENGENEINH = 'g' OR I_QALS-MENGENEINH = 'G' .
    E_SAMPLE_QUANTITY = LS_ZCCAT0011-REF1 * 1000.
  ELSE.
    E_SAMPLE_QUANTITY = LS_ZCCAT0011-REF1.
  ENDIF.

  E_EXIT_ACTIV = 'X'.


ENDIF.
