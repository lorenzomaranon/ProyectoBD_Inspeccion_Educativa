# Escenario de prueba 2: Una familia pide cita y el caso acaba en una visita

> Todas las personas, centros y datos son inventados.

## 1. Situación

**Marta Ruiz**, madre de **Hugo Gil** (alumno del IES Mirador de la Peña), solicita el 30 de noviembre de 2026 por el portal una cita por un posible caso de acoso y adjunta dos documentos. Conserjería la concierta para el 10 de diciembre con el inspector **Javier Mena**, que le asigna prioridad urgente y redacta una anotación sobre el centro.

La jefa **Carmen Soto** programa una visita el 11 de diciembre. Javier vuelve a casa a las 14:40, corrige después la hora a las **15:20** y escribe el informe. Además pide 3 días de asuntos personales. En el centro, la profesora responsable, **Elena Cano**, es también tutora legal de otra alumna.

## 2. Diagrama de objetos

![Diagrama de objetos](escenario_2_objetos.png)

El diagrama muestra el estado final esperado en un caso real.

## 3. Clases del modelo conceptual que intervienen

![Modelo conceptual](escenario_2_mc.png)

## 4. Qué ocurre en la base de datos

Resultado de ejecutar los scripts del repositorio sobre MariaDB 13.0.2: **24 de 27 pasos se comportan como se esperaba**.

El script fija la fecha actual en el 30-11-2026 con `SET timestamp`, de modo que RN-04 da el mismo resultado se ejecute el día que se ejecute. Al terminar la restaura con `SET timestamp = DEFAULT`.

| Paso | Quién | Qué ocurre | En la base de datos | Regla o requisito | Resultado |
|---|---|---|---|---|---|
| 2.1 | Marta | Solicita la cita por el portal (debe aceptarse) | `Citas` n.º 1, PendienteDeRevision, sin fecha, hora ni inspector | RC-06, RC-15 | OK |
| 2.2 | Marta | Adjunta dos documentos (debe aceptarse) | Dos filas en `DocumentosCita` | RI-12 | OK |
| 2.3 | Marta | Intenta pedir cita sobre Noa, que no es su hija (debe rechazarse) | El disparador de tutela lo rechaza | RN-09 | OK |
| 2.4 | Conserjería | Intenta ponerle prioridad antes de concertarla (debe rechazarse) | Rechazado por el CHECK `ch_citas_prioridad`: la cita sigue pendiente | RN-14 | OK |
| 2.5 | Conserjería | Intenta concertarla sin inspector (debe rechazarse) | Rechazado por el CHECK de cita concertada | RN-10 | OK |
| 2.6 | Conserjería | Intenta concertarla en una fecha ya pasada (debe rechazarse) | `trCitasFechasUpd` lo rechaza: el 15-01-2026 es anterior al 30-11-2026 | RN-04 | OK |
| 2.7 | Conserjería | Concierta la cita con Javier el 10/12 a las 10:00 (debe aceptarse) | La cita pasa a Concertada | RC-07 | OK |
| 2.8 | Javier | Asigna prioridad urgente a la cita (debe aceptarse) | `Citas.Prioridad` = urgente | RC-03 | OK |
| 2.9 | Javier | Redacta una anotación sobre el instituto (debe aceptarse) | Nueva fila en `Anotaciones`, prioridad alta | RI-13 | OK |
| 2.10 | Carmen | Asigna a Raúl, de otra zona, una visita al instituto (debe rechazarse) | En un caso real debería rechazarse: un inspector trabaja en su zona | Glosario, RC-05 | **FALLA** (obtenido: Aceptado) |
| 2.11 | Carmen | Asigna a Javier una visita a la misma hora que su cita (debe rechazarse) | En un caso real debería avisar; RN-05 solo mira actividades | Sin regla | **FALLA** (obtenido: Aceptado) |
| 2.12 | Carmen | Programa la visita a Javier el 11/12 (debe aceptarse) | Nueva fila en `Visitas` (`v1`), Pendiente | RC-05, RC-09 | OK |
| 2.13 | Javier | Realiza la visita (debe aceptarse) | `v1.Estado` pasa a Finalizada | RC-11 | OK |
| 2.14 | Javier | Registra el desplazamiento: llegada a las 14:40 (debe aceptarse) | `Desplazamientos` desde Cádiz | RN-01 | OK |
| 2.15 | Sistema | Genera la dieta (debe aceptarse) | Nueva fila en `Dietas` | RN-02 | OK |
| 2.16 | Sistema | Comprueba el plus con llegada a las 14:40 (comprobación) | Sin plus | RN-02 | OK |
| 2.17 | Javier | Corrige la hora de llegada a las 15:20 (debe aceptarse) | El disparador recalcula la dieta | RN-02 | OK |
| 2.18 | Sistema | Comprueba el plus tras la corrección (comprobación) | Almuerzo pasa a verdadero | RN-02 | OK |
| 2.19 | Carmen | Consulta el importe (comprobación) | 65 km x 0,24 + 20 = 35,60 euros. No existe la función `fImporteDieta` que cita la memoria: el escenario calcula el importe con una consulta | RN-01, RC-01 | OK |
| 2.20 | Javier | Escribe el informe con prioridad alta (debe aceptarse) | Nueva fila en `Informes` | RI-17 | OK |
| 2.21 | Sistema | Actualiza la prioridad del instituto (comprobación) | Media de urgente (4), alta (3) y alta (3) = 3,33, es decir, alta. No existen la función `fPrioridadCentro` ni los triggers que cita la memoria | RN-03, RC-17 | **FALLA** (obtenido: baja) |
| 2.22 | Marta | Consulta el estado de su cita (comprobación) | Concertada | RC-14 | OK |
| 2.23 | Javier | Pide 3 días de asuntos personales (debe aceptarse) | Nueva fila en `DiasAsuntosPersonales` | RI-20 | OK |
| 2.24 | Javier | Consulta los días que le quedan (comprobación) | 4 - 3 = 1 | RC-02 | OK |
| 2.25 | Javier | Intenta subir la solicitud a 5 días (debe rechazarse) | Rechazado: solo hay 4 | RN-11 | OK |
| 2.26 | Centro | Intenta hacer a Elena responsable de otro colegio (debe rechazarse) | Rechazado: no trabaja allí | RN-13 | OK |
| 2.27 | Centro | Intenta nombrar un segundo responsable en el instituto (debe rechazarse) | Rechazado por la clave alternativa | RN-13 | OK |

## 5. Problemas detectados en un caso real

- **La zona no se controla.** Se puede asignar a un inspector un centro de otra zona.
- **Las citas no están en el calendario.** Se puede asignar una visita a un inspector a la hora a la que tiene una cita.
- **Un centro puede quedarse sin responsable** (CEIP Pinsapar en este escenario), aunque RN-13 exige exactamente uno. La memoria ya lo recoge como restricción documentada.
- **Los días de asuntos personales no tienen fecha**, así que no se puede impedir asignar actividades en un día libre.

## 6. Cómo ejecutarlo

Sobre una base de datos recién creada: `00`, `01`, `03`, `04` y después `escenario_2_pruebas.sql`, sin cargar `02_poblar_inserts.sql`. La última tabla muestra OK o FALLA en cada paso.
