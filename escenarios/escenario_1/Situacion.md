# Escenario de prueba 1: Una jornada con dos centros y regreso a casa a las 16:00

> Todas las personas, centros y datos son inventados.

## 1. Situación

La inspectora jefa **Carmen Soto** planifica el miércoles 9 de diciembre de 2026 de la inspectora **Lucía Prado**, de la zona Bahía de Cádiz: una visita al **IES Bahía Azul** (09:00-11:00), otra al **CEIP Las Salinas** (12:00-14:30) y una tarea de redacción por la tarde (17:00-18:00).

Lucía sale de Cádiz a las 08:30, hace la primera visita, se desplaza directamente al segundo centro (9 km) y **vuelve a su casa a las 16:00**. Rellena un informe por visita; el de Las Salinas es de prioridad alta.

## 2. Diagrama de objetos

![Diagrama de objetos](escenario_1_objetos.png)

El diagrama muestra el estado final esperado en un caso real.

## 3. Clases del modelo conceptual que intervienen

![Modelo conceptual](escenario_1_mc.png)

## 4. Qué ocurre en la base de datos

Resultado de ejecutar los scripts del repositorio sobre MariaDB 13.0.2: **15 de 21 pasos se comportan como se esperaba**.

El desplazamiento del paso 1.14 ya no lleva Destino, porque el modelo conceptual y el relacional no lo guardan (el destino es el centro de la visita). `01_tablas.sql` todavía tiene la columna `Destino` y el CHECK `ch_desplazamientos_tramo` la exige cuando hay `Origen`, así que el 1.14 se rechaza y arrastra a los pasos 1.15, 1.17, 1.18 y 1.20. Con `01_tablas.sql` sin `Destino`, estos cinco pasos dan OK y el resultado es **20 de 21** (solo falla el 1.21).

| Paso | Quién | Qué ocurre | En la base de datos | Regla o requisito | Resultado |
|---|---|---|---|---|---|
| 1.1 | Carmen | Asigna la visita al IES Bahía Azul (debe aceptarse) | Nueva fila en `Visitas` (`v1`), Pendiente. Se comprueban jefe y solapamientos | RI-16 | OK |
| 1.2 | Carmen | Asigna la visita al CEIP Las Salinas (debe aceptarse) | Nueva fila en `Visitas` (`v2`), Pendiente | RI-16 | OK |
| 1.3 | Carmen | Asigna una tarea por la tarde (debe aceptarse) | Nueva fila en `Tareas`; su OID sale de la misma secuencia | RI-15 | OK |
| 1.4 | Lucía | Intenta asignarse una tarea firmando como jefa (debe rechazarse) | El disparador de jefe la rechaza | RN-08 | OK |
| 1.5 | Carmen | Intenta añadir una tarea a las 10:00, durante la primera visita (debe rechazarse) | El disparador de solapamiento la rechaza | RN-05 | OK |
| 1.6 | Lucía | Intenta registrar el desplazamiento antes de hacer la visita (debe rechazarse) | Rechazado: la visita sigue Pendiente | RN-06 | OK |
| 1.7 | Lucía | Intenta escribir el informe antes de hacer la visita (debe rechazarse) | `trInformesVisitaFinalizadaIns` lo rechaza: la visita sigue Pendiente | RN-06 | OK |
| 1.8 | Lucía | Termina la primera visita (debe aceptarse) | `v1.Estado` pasa a Finalizada | RC-11 | OK |
| 1.9 | Lucía | Intenta devolver la visita finalizada a Pendiente (debe rechazarse) | `trVisitasEstado` lo rechaza: una visita finalizada no puede cambiar de estado | RN-07 | OK |
| 1.10 | Lucía | Registra el primer desplazamiento: sale de Cádiz (debe aceptarse) | `Desplazamientos` (`d1`) sin origen, km ni llegada | RN-01 | OK |
| 1.11 | Lucía | Rellena el informe de la primera visita (debe aceptarse) | `Informes` (`i1`), prioridad media | RI-17 | OK |
| 1.12 | Lucía | Intenta alargar la primera visita hasta las 12:15 (debe rechazarse) | Rechazado: pisa la segunda visita | RN-05 | OK |
| 1.13 | Lucía | Termina la segunda visita (debe aceptarse) | `v2.Estado` pasa a Finalizada | RC-11 | OK |
| 1.14 | Lucía | Registra el tramo entre centros y la llegada a casa a las 16:00 (debe aceptarse) | `Desplazamientos` (`d2`) con origen, 9 km y llegada, sin destino | RN-01, RN-12 | **FALLA** (obtenido: rechazado por `ch_desplazamientos_tramo`, que exige `Destino`) |
| 1.15 | Lucía | Intenta poner hora de llegada también al primer desplazamiento (debe rechazarse) | Rechazado: no es el último del día | RN-12 | **FALLA** (obtenido: Aceptado, porque `d2` no existe tras el 1.14) |
| 1.16 | Sistema | Genera la dieta del primer desplazamiento (debe aceptarse) | `Dietas`: Almuerzo = falso | RN-02 | OK |
| 1.17 | Sistema | Genera la dieta del segundo; se envía Almuerzo = falso a propósito (debe aceptarse) | El disparador ignora el valor y calcula Almuerzo = verdadero | RN-02 | **FALLA** (obtenido: rechazado por la clave ajena, `d2` no existe) |
| 1.18 | Sistema | Comprueba el plus de almuerzo (comprobación) | 16:00 es posterior a las 15:00 | RN-02 | **FALLA** (obtenido: NULL, no hay dieta) |
| 1.19 | Lucía | Rellena el informe de la segunda visita (debe aceptarse) | `Informes` (`i2`), prioridad alta | RI-17 | OK |
| 1.20 | Carmen | Consulta el importe del día (comprobación) | (15 + 9) km x 0,24 + 20 = 25,76 euros. No existe la función `fImporteDieta` que cita la memoria: el escenario calcula el importe con una consulta | RN-01, RC-01 | **FALLA** (obtenido: 3,60, solo la dieta de `d1`) |
| 1.21 | Sistema | Actualiza la prioridad del CEIP Las Salinas (comprobación) | Su único informe es alto: debería pasar de baja a alta. No existen la función `fPrioridadCentro` ni los triggers que cita la memoria | RN-03, RC-17 | **FALLA** (obtenido: baja) |

## 5. Problemas detectados en un caso real

- **La vuelta a Cádiz no se paga.** El glosario define el Centro de Cádiz como el punto desde el que se miden los km de ida y vuelta, pero RN-01 solo suma los km de Cádiz al primer centro y los tramos entre centros. El regreso desde Las Salinas (16 km) no se cuenta: con RN-01 se pagan 25,76 euros; con el glosario serían 29,60 euros ((15 + 9 + 16) x 0,24 + 20). Hay que decidir cuál de los dos es correcto.
- **Origen es texto libre.** Se puede escribir como origen un centro que no existe o que no es el de la visita anterior.
- **Curso no tiene fechas de inicio y fin** ni asociación con Desplazamiento, así que la consulta del importe fija el curso a mano.
- **Una visita que se alarga no puede registrar su hora real** si pisa la siguiente: cumple RN-05, pero antes hay que mover la segunda actividad.

## 6. Cómo ejecutarlo

Sobre una base de datos recién creada: `00`, `01`, `03`, `04` y después `escenario_1_pruebas.sql`, sin cargar `02_poblar_inserts.sql`. La última tabla muestra OK o FALLA en cada paso.
