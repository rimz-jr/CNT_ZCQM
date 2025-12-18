*&---------------------------------------------------------------------*
*& Include          ZXQEVU06
*&---------------------------------------------------------------------*



SELECT SINGLE WERK
  FROM QALS
  INTO @DATA(LV_WERK)
  WHERE PRUEFLOS = @I_LOT_NUMBER.

IF LV_WERK = 'CTD1'.
  SET PARAMETER ID 'QLS' FIELD I_LOT_NUMBER.

  CALL TRANSACTION 'ZCQM003' AND SKIP FIRST SCREEN.

  E_EXIT_ACTIV = 'X'.
ENDIF.
