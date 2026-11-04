-- Change: ap-ticket-75135-balanza-saldo-ini-apertura | Task: 1.4
-- Objetivo: comparar tiempos y resultados de PROC_BALANZA_COMPROBACION4_ANT (SP anterior) contra
--           PROC_BALANZA_COMPROBACION4 (version optimizada), en jardin-paz-col.
--           Escribe: TABLA_TEMPORAL_FILTRO (filtro -75135, se borra al final) y, al ejecutar la version
--           optimizada, SEMI_BALANZA_COMPROBACION / TABLA_TEMPORAL_FILTRO con codigos de GEN_TABLA_FILTRO
--           (los limpia el mantenimiento nocturno). Ejecutar solo con el ok del desarrollador.
-- Inverso: el DELETE del paso 4.

-- 1. Filtro de cuentas: todas las cuentas de movimiento, con un codigo de filtro fijo que no sale de
--    ningun generador.
INSERT INTO TABLA_TEMPORAL_FILTRO (CLAVE_UNICA, FILTRO)
SELECT C.COD_CUENTA, -75135
FROM CUENTAS C
WHERE C.DE_MOVIMIENTO = 1;

-- 2. Resultados. Una ejecucion por caso, reemplazando <DESDE>, <HASTA>, <EJERCICIO>, <EMPRESA> y
--    <AJUSTE> (0 / 1). Devuelve solo las cuentas con diferencias (DIF_* = anterior - optimizado).
--    Sin FULL JOIN: en Firebird 3 se resuelve con nested loop y re-ejecuta un SP por cada fila del
--    otro (la primera version colgo mas de 30 minutos). Con UNION ALL + GROUP BY cada SP corre una vez.
--    EN_ANT / EN_NUE detectan cuentas que salen en un solo SP.
--
--    2a. Rangos que NO empiezan en el inicio del ejercicio: tiene que dar 0 filas.
SELECT X.COD_CUENTA, MAX(X.EN_ANT) AS EN_ANT, MAX(X.EN_NUE) AS EN_NUE,
  SUM(X.SID) AS DIF_SID, SUM(X.SIH) AS DIF_SIH, SUM(X.D) AS DIF_D, SUM(X.H) AS DIF_H, SUM(X.S) AS DIF_S
FROM (
  SELECT COD_CUENTA, 1 AS EN_ANT, 0 AS EN_NUE, SALDO_INI_DEBE AS SID, SALDO_INI_HABER AS SIH,
    DEBE AS D, HABER AS H, SALDO_DEBE - SALDO_HABER AS S
  FROM PROC_BALANZA_COMPROBACION4_ANT('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>)
  UNION ALL
  SELECT COD_CUENTA, 0, 1, -SALDO_INI_DEBE, -SALDO_INI_HABER,
    -DEBE, -HABER, SALDO_HABER - SALDO_DEBE
  FROM PROC_BALANZA_COMPROBACION4('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>)
) X
GROUP BY X.COD_CUENTA
HAVING MAX(X.EN_ANT) <> MAX(X.EN_NUE)
OR SUM(X.SID) <> 0 OR SUM(X.SIH) <> 0 OR SUM(X.D) <> 0 OR SUM(X.H) <> 0 OR SUM(X.S) <> 0;

--    2b. Rangos que empiezan en el inicio del ejercicio: la apertura pasa de Debe/Haber a S Ini, asi que
--        se compara S Ini + movimientos y el saldo. Tiene que dar 0 filas.
SELECT X.COD_CUENTA, MAX(X.EN_ANT) AS EN_ANT, MAX(X.EN_NUE) AS EN_NUE,
  SUM(X.TD) AS DIF_TD, SUM(X.TH) AS DIF_TH, SUM(X.S) AS DIF_S
FROM (
  SELECT COD_CUENTA, 1 AS EN_ANT, 0 AS EN_NUE, SALDO_INI_DEBE + DEBE AS TD, SALDO_INI_HABER + HABER AS TH,
    SALDO_DEBE - SALDO_HABER AS S
  FROM PROC_BALANZA_COMPROBACION4_ANT('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>)
  UNION ALL
  SELECT COD_CUENTA, 0, 1, -(SALDO_INI_DEBE + DEBE), -(SALDO_INI_HABER + HABER),
    SALDO_HABER - SALDO_DEBE
  FROM PROC_BALANZA_COMPROBACION4('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>)
) X
GROUP BY X.COD_CUENTA
HAVING MAX(X.EN_ANT) <> MAX(X.EN_NUE)
OR SUM(X.TD) <> 0 OR SUM(X.TH) <> 0 OR SUM(X.S) <> 0;

-- 3. Tiempos: misma consulta para cada SP, 3 iteraciones (analyze-query-performance), alternando cual
--    corre primero para no favorecer al segundo por cache.
SELECT COUNT(*) FROM PROC_BALANZA_COMPROBACION4_ANT('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>);
SELECT COUNT(*) FROM PROC_BALANZA_COMPROBACION4('<DESDE>', '<HASTA>', <EJERCICIO>, -75135, <EMPRESA>, <AJUSTE>);

-- 4. Limpieza del filtro de cuentas.
DELETE FROM TABLA_TEMPORAL_FILTRO WHERE FILTRO = -75135;
