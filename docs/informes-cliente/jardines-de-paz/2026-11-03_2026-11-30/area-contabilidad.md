# Informe de actividades — Contabilidad — Jardines de Paz S.A.

06/12/2026 · <firma>

Para: Área de Contabilidad. Período: 03/11/2026 al 30/11/2026. Informe sobre el ticket 75135
("Error inventario y balance").

## Resumen

Corregimos la Balanza de Comprobación ("Inventario y Balances"): cuando se emitía desde el primer día
del ejercicio, el asiento de apertura aparecía sumado en las columnas Debe y Haber del período, y el
saldo inicial quedaba vacío. Ahora la apertura se muestra como saldo inicial (S Ini D / S Ini H) y las
columnas Debe y Haber reflejan solo los movimientos del período. El saldo final de cada cuenta no
cambia. El área probó la corrección en su instalación y dio su conformidad el 30/11/2026; la
corrección ya está en producción.

## Detalle por ítem

### 1.1 Balanza de Comprobación: saldo inicial correcto al emitir desde el inicio del ejercicio

**Situación anterior**: al emitir la Balanza de Comprobación con fecha desde igual al primer día del
ejercicio (por ejemplo, 01/01/2026), el importe del asiento de apertura se sumaba a los movimientos
del período en las columnas Debe / Haber, y las columnas de saldo inicial quedaban en blanco. El saldo
final era correcto, pero los movimientos del período quedaban inflados por la apertura y el saldo
anterior no se veía. Con rangos que empezaban después del primer día del ejercicio el reporte ya
funcionaba bien.

Caso con el que se detectó: cuenta 110505 Caja General, rango 01/01/2026 al 31/01/2026.

| Columna | Antes de la corrección | Después de la corrección |
|---|---|---|
| S Ini D | (vacío) | 165.980.255,85 |
| Debe | 463.397.189,68 | 297.416.933,83 |
| Haber | 403.700.213,00 | 403.700.213,00 |
| Saldo D | 59.696.976,68 | 59.696.976,68 |

El Debe anterior (463.397.189,68) era la suma de los movimientos de enero (297.416.933,83) más la
apertura (165.980.255,85).

**Qué cambió**:

- Con fecha desde igual al primer día del ejercicio, la apertura va a S Ini D / S Ini H: S Ini D
  muestra la suma del debe de la apertura y S Ini H la suma de su haber, sin compensarlos entre sí.
  Debe y Haber muestran solo los movimientos del rango.
- Con fecha desde posterior al primer día del ejercicio no hay cambios: el saldo inicial es el neto de
  la apertura más los movimientos anteriores al rango, y Debe / Haber, solo los del rango.
- El criterio es el mismo que ya usaba la Balanza NIF, de modo que las dos versiones muestran la
  apertura de la misma forma.
- Vale para cualquier ejercicio, no solo para 2026.
- Aprovechamos la corrección para reorganizar el cálculo de la balanza, que se emite de forma más
  ágil. El área lo comprobó en sus pruebas.

**Impacto en datos**: no se modificó ningún asiento, cuenta ni saldo registrado. Cambió solo cómo la
Balanza de Comprobación reparte la información entre las columnas. Contamos con un respaldo del
cálculo anterior por si hiciera falta volver atrás.

**Cómo verificarlo**: en el módulo de Contabilidad, Listados > Balanza de Comprobación, emitir el
ejercicio 2026 con rango 01/01/2026 al 31/01/2026 y revisar la cuenta 110505 Caja General: debe
mostrar los valores de la columna "Después de la corrección" de la tabla anterior. Una cuenta que solo
tiene apertura y no tuvo movimientos en enero muestra el importe en S Ini y Debe / Haber en cero.

**A tener en cuenta**:

- Si se compara contra una balanza emitida antes de la corrección con rango desde el 01/01, las
  columnas Debe y Haber van a mostrar importes menores (ya no incluyen la apertura). El saldo final de
  cada cuenta y los totales de saldo son los mismos.
- Una cuenta con apertura al debe y al haber a la vez muestra importes en S Ini D y en S Ini H, sin
  compensar, como en la Balanza NIF. El saldo final es el neto.
- No hubo que cambiar la Balanza NIF ni el Listado Mayor y Balance Mensual: ya mostraban la apertura
  como saldo anterior.

**Referencia**: ticket 75135 ("Error inventario y balance"). Corrección y verificaciones del cálculo:
03/11/2026. Conformidad del área tras probarla en su instalación: 30/11/2026. Estado: en producción.

## Decisiones tomadas en conjunto

| Fecha | Tema | Decisión | Quién la tomó |
|---|---|---|---|
| 03/11/2026 | Cómo mostrar la apertura en el saldo inicial | Sumas de debe y haber de la apertura sin compensar, igual que la Balanza NIF | Equipo de desarrollo |
| 30/11/2026 | Validación de la corrección | El área probó la Balanza de Comprobación en su instalación y dio su conformidad | Área de Contabilidad |

## Pendientes y consultas abiertas

No quedan pendientes del área sobre este ticket. El otro pedido del mismo ticket (exportar
transferencias de fondos) se respondió por separado.
