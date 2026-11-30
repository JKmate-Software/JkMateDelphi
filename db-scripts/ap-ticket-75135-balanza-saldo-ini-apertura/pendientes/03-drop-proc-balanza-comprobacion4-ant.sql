-- Change: ap-ticket-75135-balanza-saldo-ini-apertura | Task: 5.1 | Base: jardin-paz-col
-- Objetivo: borrar la copia PROC_BALANZA_COMPROBACION4_ANT, creada solo para comparar resultados y tiempos
--           contra la version optimizada (task 1.4). Verificado el 2026-11-30: nada depende de ella en
--           RDB$DEPENDENCIES. No se lleva a otros clientes (solo existe en la base del change).

DROP PROCEDURE PROC_BALANZA_COMPROBACION4_ANT;
