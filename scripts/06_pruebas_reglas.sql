-- =====================================================================
-- 06_pruebas_reglas.sql · Pruebas de las restricciones (apartado 4.5)
-- Base de datos: inspeccion_educativa (MariaDB)
--
-- Se ejecuta ENTERO, después de 00 → 01 → 02 → 03 → 04.
-- No cambia los datos: crea sus propios datos de prueba dentro de una
-- transacción y al final hace ROLLBACK. Sirve con la BD vacía o poblada.
--
-- Cada prueba intenta algo y apunta el resultado en una tabla:
--   * pruebaError  : la sentencia DEBE ser rechazada (trigger, CHECK,
--                    clave...). Si la BD la acepta, la prueba falla.
--   * pruebaAcepta : la sentencia DEBE aceptarse (caso correcto).
--   * pruebaValor  : comprueba un valor calculado por el sistema.
-- Al final se muestra la tabla de resultados: todo debería salir 'OK'.
-- =====================================================================

USE inspeccion_educativa;

DROP PROCEDURE IF EXISTS pruebaError;
DROP PROCEDURE IF EXISTS pruebaAcepta;
DROP PROCEDURE IF EXISTS pruebaValor;

DROP TEMPORARY TABLE IF EXISTS ResultadosPruebas;
CREATE TEMPORARY TABLE ResultadosPruebas (
    Num INT AUTO_INCREMENT PRIMARY KEY,
    Regla VARCHAR(40),
    Prueba VARCHAR(200),
    Resultado VARCHAR(10),
    Detalle VARCHAR(300)
) ENGINE = MEMORY;   -- MEMORY: no le afecta el ROLLBACK del final

DELIMITER //

-- La sentencia pSql debe dar error y el mensaje debe contener pEsperado.
CREATE PROCEDURE pruebaError(IN pRegla VARCHAR(40), IN pPrueba VARCHAR(200),
                             IN pSql VARCHAR(2000), IN pEsperado VARCHAR(200))
BEGIN
    DECLARE vMsg VARCHAR(300) DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION, SQLWARNING
        GET DIAGNOSTICS CONDITION 1 vMsg = MESSAGE_TEXT;
    EXECUTE IMMEDIATE pSql;
    IF vMsg IS NULL THEN
        INSERT INTO ResultadosPruebas (Regla, Prueba, Resultado, Detalle)
        VALUES (pRegla, pPrueba, 'FALLA', 'La BD la ha ACEPTADO y debía rechazarla');
    ELSEIF vMsg LIKE CONCAT('%', pEsperado, '%') THEN
        INSERT INTO ResultadosPruebas (Regla, Prueba, Resultado, Detalle)
        VALUES (pRegla, pPrueba, 'OK', CONCAT('Rechazada: ', vMsg));
    ELSE
        INSERT INTO ResultadosPruebas (Regla, Prueba, Resultado, Detalle)
        VALUES (pRegla, pPrueba, 'FALLA', CONCAT('Rechazada, pero por otro motivo: ', vMsg));
    END IF;
END//

-- La sentencia pSql debe ejecutarse sin error.
CREATE PROCEDURE pruebaAcepta(IN pRegla VARCHAR(40), IN pPrueba VARCHAR(200),
                              IN pSql VARCHAR(2000))
BEGIN
    DECLARE vMsg VARCHAR(300) DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION, SQLWARNING
        GET DIAGNOSTICS CONDITION 1 vMsg = MESSAGE_TEXT;
    EXECUTE IMMEDIATE pSql;
    INSERT INTO ResultadosPruebas (Regla, Prueba, Resultado, Detalle)
    VALUES (pRegla, pPrueba, IF(vMsg IS NULL, 'OK', 'FALLA'),
            IF(vMsg IS NULL, 'Aceptada', CONCAT('Rechazada y debía aceptarse: ', vMsg)));
END//

-- Compara un valor obtenido con el esperado.
CREATE PROCEDURE pruebaValor(IN pRegla VARCHAR(40), IN pPrueba VARCHAR(200),
                             IN pObtenido VARCHAR(100), IN pEsperado VARCHAR(100))
BEGIN
    INSERT INTO ResultadosPruebas (Regla, Prueba, Resultado, Detalle)
    VALUES (pRegla, pPrueba, IF(pObtenido <=> pEsperado, 'OK', 'FALLA'),
            CONCAT('Esperado: ', COALESCE(pEsperado, 'NULL'),
                   ' · Obtenido: ', COALESCE(pObtenido, 'NULL')));
END//

DELIMITER ;

START TRANSACTION;

-- =====================================================================
-- DATOS DE PRUEBA (OID altos para no chocar con los datos de 02)
-- =====================================================================
INSERT INTO Zonas (Codigo, Nombre) VALUES (900, 'Zona de pruebas');
INSERT INTO CentrosEducativos (Identificacion, Nombre, Zona, Ubicacion, Prioridad, KmDesdeCadiz) VALUES
    (901, 'Centro de pruebas A', 900, 'Calle Prueba 1', 'baja', 30),
    (902, 'Centro de pruebas B', 900, 'Calle Prueba 2', 'baja', 45);

INSERT INTO Personas (oid_Persona, DNI, Nombre, Apellidos) VALUES
    (9001, '90000001A', 'Jefa', 'De Pruebas'),
    (9002, '90000002B', 'Inspector', 'De Pruebas'),
    (9003, '90000003C', 'Inspectora', 'Segunda'),
    (9004, '90000004D', 'Alumno', 'De Pruebas'),
    (9005, '90000005E', 'Tutora', 'De Pruebas'),
    (9006, '90000006F', 'Tutor', 'Ajeno'),
    (9007, '90000007G', 'Profesora', 'De Pruebas'),
    (9008, '90000008H', 'Profesor', 'Segundo');

-- La persona 9001 es la inspectora jefa de las pruebas.
INSERT INTO Inspectores (oid_Persona, esJefe, Zona) VALUES (9001, TRUE, 900);
SET @jefe = 9001;
INSERT INTO Inspectores (oid_Persona, esJefe, Zona) VALUES (9002, FALSE, 900), (9003, FALSE, 900);
-- 9009: inspector de OTRA zona (899), para RN-15.
INSERT INTO Zonas (Codigo, Nombre) VALUES (899, 'Otra zona de pruebas');
INSERT INTO Personas (oid_Persona, DNI, Nombre, Apellidos) VALUES (9009, '90000009J', 'Inspector', 'Otra Zona');
INSERT INTO Inspectores (oid_Persona, esJefe, Zona) VALUES (9009, FALSE, 899);

INSERT INTO Alumnos (oid_Persona, Centro) VALUES (9004, 901);
INSERT INTO TutoresLegales (oid_Persona) VALUES (9005), (9006);
INSERT INTO Tutelas (Tutor, Alumno, Parentesco) VALUES (9005, 9004, 'Madre');
INSERT INTO Profesores (oid_Persona, Centro, CentroResponsable) VALUES (9007, 901, 901), (9008, 902, NULL);

-- Actividades del inspector 9002 el 10-mar-2027 (OID altos, dentro de SMALLINT)
INSERT INTO Visitas (oid_Visita, Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES
    (32001, '2027-03-10', '09:00', '10:00', 'Finalizada', 9002, @jefe, 901),  -- 1.ª del día
    (32002, '2027-03-10', '11:00', '12:00', 'Finalizada', 9002, @jefe, 902),  -- 2.ª del día
    (32003, '2027-03-11', '09:00', '10:00', 'Pendiente',  9002, @jefe, 901),
    (32004, '2027-03-12', '09:00', '10:00', 'Finalizada', 9003, @jefe, 901);  -- sin desplazamiento
INSERT INTO Tareas (oid_Tarea, Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe) VALUES
    (32501, '2027-03-10', '13:00', '14:00', 'Tarea de pruebas', 9002, @jefe);

-- Desplazamientos del 10-mar: el primero sale de Cádiz, el segundo es un tramo
-- entre centros y es el último del día (lleva la llegada al domicilio).
INSERT INTO Desplazamientos (oid_Visita, HoraSalida, HoraLlegadaDomicilio, Origen, Km) VALUES
    (32001, '08:15', NULL, NULL, NULL),
    (32002, '10:15', '16:30', 'Centro de pruebas A', 20);

INSERT INTO Cursos (Nombre, DiasTotales, TarifaKm, PlusAlmuerzo) VALUES ('2090-91', 6, 0.24, 20);
INSERT INTO DiasAsuntosPersonales (Inspector, Curso, DiasSolicitados) VALUES (9002, '2090-91', 4);

-- =====================================================================
-- RN-01 · Importe de la dieta (derivado, no se guarda)
-- =====================================================================
-- Se calculará con la función fImporteDieta cuando esté en 03. Por ahora
-- solo se comprueban los CHECK de Desplazamientos.
CALL pruebaError('RN-01 / CHECK', 'Tramo con origen pero sin km',
    'UPDATE Desplazamientos SET Origen = ''Centro de pruebas A'', Km = NULL WHERE oid_Visita = 32001',
    'ch_desplazamientos_tramo');
CALL pruebaError('RN-01 / CHECK', 'Km negativos en un tramo',
    'UPDATE Desplazamientos SET Km = -5 WHERE oid_Visita = 32002', 'ch_desplazamientos_tramo');
CALL pruebaError('CHECK', 'KmDesdeCadiz negativo',
    'UPDATE CentrosEducativos SET KmDesdeCadiz = -1 WHERE Identificacion = 901', 'ch_KmDesdeCadiz');

-- =====================================================================
-- RN-02 · Plus de almuerzo: Almuerzo = llegada al domicilio > 15:00
-- =====================================================================
INSERT INTO Dietas (oid_Visita, Almuerzo) VALUES (32001, TRUE);   -- se escribe TRUE a mano
INSERT INTO Dietas (oid_Visita, Almuerzo) VALUES (32002, FALSE);  -- se escribe FALSE a mano
CALL pruebaValor('RN-02', 'Sin hora de llegada: no hay almuerzo aunque se escriba TRUE',
    (SELECT Almuerzo FROM Dietas WHERE oid_Visita = 32001), '0');
CALL pruebaValor('RN-02', 'Llegada a las 16:30: hay almuerzo aunque se escriba FALSE',
    (SELECT Almuerzo FROM Dietas WHERE oid_Visita = 32002), '1');
UPDATE Desplazamientos SET HoraLlegadaDomicilio = '14:30' WHERE oid_Visita = 32002;
CALL pruebaValor('RN-02', 'Se cambia la llegada a las 14:30: el almuerzo pasa a FALSE',
    (SELECT Almuerzo FROM Dietas WHERE oid_Visita = 32002), '0');
UPDATE Dietas SET Almuerzo = TRUE WHERE oid_Visita = 32002;
CALL pruebaValor('RN-02', 'UPDATE manual de Almuerzo a TRUE: se ignora',
    (SELECT Almuerzo FROM Dietas WHERE oid_Visita = 32002), '0');
UPDATE Desplazamientos SET HoraLlegadaDomicilio = '16:30' WHERE oid_Visita = 32002;

-- =====================================================================
-- RN-03 · Prioridad del centro = media de anotaciones, citas e informes
-- =====================================================================
-- Una anotación 'alta' (3) y otra 'baja' (1) en el centro 902: media 2 = 'media'.
INSERT INTO Anotaciones (Fecha, Titulo, Descripcion, Prioridad, Inspector, Centro)
VALUES ('2027-03-01', 'Prueba 1', 'Anotación de pruebas', 'alta', 9002, 902),
       ('2027-03-02', 'Prueba 2', 'Anotación de pruebas', 'baja', 9002, 902);
CALL pruebaValor('RN-03', 'Centro con una anotación alta y otra baja: prioridad media',
    (SELECT Prioridad FROM CentrosEducativos WHERE Identificacion = 902), 'media');
-- Un informe 'urgente' (4) sube la media a 2,67 = 'alta'. Al borrar la visita,
-- su informe se borra en cascada y la prioridad debe volver a 'media'.
INSERT INTO Visitas (oid_Visita, Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
VALUES (32005, '2027-03-20', '09:00', '10:00', 'Finalizada', 9002, @jefe, 902);
INSERT INTO Informes (oid_Visita, Prioridad, Observacion) VALUES (32005, 'urgente', 'Informe de pruebas');
CALL pruebaValor('RN-03', 'Se añade un informe urgente: prioridad alta',
    (SELECT Prioridad FROM CentrosEducativos WHERE Identificacion = 902), 'alta');
DELETE FROM Visitas WHERE oid_Visita = 32005;
CALL pruebaValor('RN-03', 'Se borra la visita (informe en cascada): vuelve a media',
    (SELECT Prioridad FROM CentrosEducativos WHERE Identificacion = 902), 'media');

-- =====================================================================
-- RN-04 · La fecha de una cita no puede ser pasada
-- =====================================================================
CALL pruebaError('RN-04', 'Cita concertada con fecha de ayer',
    'INSERT INTO Citas (Fecha, Hora, Titulo, TextoSolicitud, Estado, Prioridad, Procedencia, Tutor, Alumno, Inspector)
     VALUES (CURDATE() - INTERVAL 1 DAY, ''10:00'', ''Prueba'', ''Cita en el pasado'', ''Concertada'', ''media'', ''Agenda'', 9005, 9004, 9002)',
    'RN-04');
CALL pruebaError('RN-04', 'Cita concertada hoy pero a una hora ya pasada (00:00:01)',
    'INSERT INTO Citas (Fecha, Hora, Titulo, TextoSolicitud, Estado, Prioridad, Procedencia, Tutor, Alumno, Inspector)
     VALUES (CURDATE(), ''00:00:01'', ''Prueba'', ''Hora pasada'', ''Concertada'', ''media'', ''Agenda'', 9005, 9004, 9002)',
    'RN-04');

-- =====================================================================
-- Integridad · Estado de la visita: un único valor del ENUM
-- =====================================================================
CALL pruebaError('Integridad (ENUM)', 'Estado de visita que no está en e_EstadoVisita',
    'UPDATE Visitas SET Estado = ''Cerrada'' WHERE oid_Visita = 32003', 'Estado');

-- =====================================================================
-- RN-05 · No se solapan las actividades del mismo inspector
-- =====================================================================
CALL pruebaError('RN-05', 'Tarea de 09:30 a 10:30 encima de la visita de 09:00 a 10:00',
    'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe)
     VALUES (''2027-03-10'', ''09:30'', ''10:30'', ''Solapada'', 9002, @jefe)', 'solapa');
CALL pruebaError('RN-05', 'Visita que empieza a la misma hora que la tarea (13:00)',
    'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
     VALUES (''2027-03-10'', ''13:00'', ''13:30'', ''Pendiente'', 9002, @jefe, 902)', 'solapa');
CALL pruebaError('RN-05', 'Mover la tarea encima de la 2.ª visita (UPDATE)',
    'UPDATE Tareas SET HoraInicio = ''11:30'', HoraFin = ''12:30'' WHERE oid_Tarea = 32501', 'solapa');
CALL pruebaAcepta('RN-05', 'Otro inspector a la misma hora sí puede',
    'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe)
     VALUES (''2027-03-10'', ''09:30'', ''10:30'', ''Otro inspector'', 9003, @jefe)');
CALL pruebaAcepta('RN-05', 'Mismo inspector justo después (10:00 a 10:45)',
    'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe)
     VALUES (''2027-03-10'', ''10:00'', ''10:45'', ''Seguida'', 9002, @jefe)');

-- RN-05 con citas: una cita concertada ocupa su hora en la agenda del inspector
CALL pruebaAcepta('RN-05 (citas)', 'Cita concertada el 15-mar a las 10:00 (agenda libre)',
    'INSERT INTO Citas (Num_solicitud, Fecha, Hora, Titulo, TextoSolicitud, Estado, Prioridad, Procedencia, Tutor, Alumno, Inspector)
     VALUES (90002, ''2027-03-15'', ''10:00'', ''Prueba'', ''Cita en agenda'', ''Concertada'', ''media'', ''Agenda'', 9005, 9004, 9002)');
CALL pruebaError('RN-05 (citas)', 'Otra cita del mismo inspector a la misma hora',
    'INSERT INTO Citas (Num_solicitud, Fecha, Hora, Titulo, TextoSolicitud, Estado, Prioridad, Procedencia, Tutor, Alumno, Inspector)
     VALUES (90003, ''2027-03-15'', ''10:00'', ''Prueba'', ''Cita repetida'', ''Concertada'', ''media'', ''Agenda'', 9005, 9004, 9002)',
    'solapa');
CALL pruebaError('RN-05 (citas)', 'Visita de 09:30 a 10:30 encima de la cita de las 10:00',
    'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
     VALUES (''2027-03-15'', ''09:30'', ''10:30'', ''Pendiente'', 9002, @jefe, 901)', 'solapa');

-- =====================================================================
-- RN-15 · El responsable de una visita es de la zona del centro
-- =====================================================================
CALL pruebaError('RN-15', 'Visita a un centro de la zona 900 con un inspector de la zona 899',
    'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
     VALUES (''2027-04-05'', ''09:00'', ''10:00'', ''Pendiente'', 9009, @jefe, 901)', 'RN-15');
CALL pruebaError('RN-15', 'Cambiar el responsable de una visita por uno de otra zona (UPDATE)',
    'UPDATE Visitas SET Responsable = 9009 WHERE oid_Visita = 32003', 'RN-15');
CALL pruebaAcepta('RN-15', 'Visita con un inspector de la misma zona del centro',
    'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
     VALUES (''2027-04-05'', ''09:00'', ''10:00'', ''Pendiente'', 9003, @jefe, 902)');

-- =====================================================================
-- RN-06 · Informe y desplazamiento solo de visitas finalizadas
-- RN-07 · Una visita finalizada no puede cambiar de estado
-- =====================================================================
CALL pruebaError('RN-06', 'Desplazamiento de una visita Pendiente',
    'INSERT INTO Desplazamientos (oid_Visita, HoraSalida, HoraLlegadaDomicilio, Origen, Km)
     VALUES (32003, ''08:15'', NULL, NULL, NULL)', 'Finalizada');
CALL pruebaError('RN-06', 'Informe de una visita Pendiente',
    'INSERT INTO Informes (oid_Visita, Prioridad, Observacion) VALUES (32003, ''alta'', ''Informe adelantado'')',
    'Finalizada');
CALL pruebaError('RN-07', 'Visita con desplazamiento vuelve a Pendiente',
    'UPDATE Visitas SET Estado = ''Pendiente'' WHERE oid_Visita = 32001', 'Finalizada');
CALL pruebaError('RN-07', 'Visita finalizada SIN desplazamiento vuelve a Pendiente',
    'UPDATE Visitas SET Estado = ''Pendiente'' WHERE oid_Visita = 32004', 'RN-07');
CALL pruebaError('RN-07', 'Visita finalizada SIN desplazamiento pasa a Rechazada',
    'UPDATE Visitas SET Estado = ''Rechazada'' WHERE oid_Visita = 32004', 'RN-07');
CALL pruebaAcepta('RN-07', 'Visita Pendiente pasa a Rechazada',
    'UPDATE Visitas SET Estado = ''Rechazada'' WHERE oid_Visita = 32003');
CALL pruebaAcepta('RN-06', 'Informe de una visita Finalizada',
    'INSERT INTO Informes (oid_Visita, Prioridad, Observacion) VALUES (32001, ''media'', ''Todo correcto'')');

-- =====================================================================
-- RN-08 · El Jefe de una visita o tarea tiene esJefe = TRUE
-- =====================================================================
CALL pruebaError('RN-08', 'Visita asignada por un inspector que no es jefe',
    'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro)
     VALUES (''2027-04-01'', ''09:00'', ''10:00'', ''Pendiente'', 9003, 9002, 901)', 'jefe');
CALL pruebaError('RN-08', 'Tarea asignada por un inspector que no es jefe',
    'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe)
     VALUES (''2027-04-01'', ''11:00'', ''12:00'', ''Prueba'', 9003, 9002)', 'jefe');
CALL pruebaError('RN-08', 'Cambiar el Jefe de una visita por uno que no es jefe',
    'UPDATE Visitas SET Jefe = 9003 WHERE oid_Visita = 32003', 'jefe');

-- =====================================================================
-- RN-09 · Solo un tutor legal del alumno puede pedir la cita
-- =====================================================================
CALL pruebaError('RN-09', 'Cita pedida por un tutor que no lo es del alumno',
    'INSERT INTO Citas (Titulo, TextoSolicitud, Procedencia, Tutor, Alumno)
     VALUES (''Prueba'', ''Alumno ajeno'', ''Portal_Citas'', 9006, 9004)', 'tutor legal');
CALL pruebaAcepta('RN-09', 'Cita pedida por su tutora legal (queda PendienteDeRevision)',
    'INSERT INTO Citas (Num_solicitud, Titulo, TextoSolicitud, Procedencia, Tutor, Alumno)
     VALUES (90001, ''Prueba'', ''Cita correcta'', ''Portal_Citas'', 9005, 9004)');
CALL pruebaError('RN-09', 'Cambiar el tutor de la cita por uno ajeno (UPDATE)',
    'UPDATE Citas SET Tutor = 9006 WHERE Num_solicitud = 90001', 'tutor legal');

-- =====================================================================
-- RN-10 · Datos de la cita según su estado (CHECK)
-- =====================================================================
CALL pruebaError('RN-10', 'Cita PendienteDeRevision con fecha',
    'UPDATE Citas SET Fecha = ''2027-05-01'' WHERE Num_solicitud = 90001', 'ch_estado_cita_pendiente');
CALL pruebaError('RN-10', 'Cita Concertada sin fecha, hora ni inspector',
    'UPDATE Citas SET Estado = ''Concertada'' WHERE Num_solicitud = 90001', 'ch_estado_cita_concertada');
CALL pruebaError('RN-10', 'Cita Rechazada con inspector',
    'UPDATE Citas SET Estado = ''Rechazada'', Fecha = ''2027-05-01'', Hora = ''10:00'', Inspector = 9002 WHERE Num_solicitud = 90001',
    'ch_estado_cita_rechazada');
CALL pruebaAcepta('RN-10', 'Concertar la cita con fecha, hora e inspector',
    'UPDATE Citas SET Estado = ''Concertada'', Fecha = ''2027-05-01'', Hora = ''10:00'', Inspector = 9002, Prioridad = ''media'' WHERE Num_solicitud = 90001');

-- =====================================================================
-- RN-11 · Los días solicitados no superan los DiasTotales del curso
-- =====================================================================
CALL pruebaError('RN-11', 'Pedir 7 días en un curso de 6',
    'UPDATE DiasAsuntosPersonales SET DiasSolicitados = 7 WHERE Inspector = 9002 AND Curso = ''2090-91''',
    'DiasSolicitados supera');
CALL pruebaError('RN-11', 'Alta de días por encima del total',
    'INSERT INTO DiasAsuntosPersonales (Inspector, Curso, DiasSolicitados) VALUES (9003, ''2090-91'', 10)',
    'DiasSolicitados supera');
CALL pruebaError('RN-11', 'Bajar los DiasTotales del curso por debajo de lo ya pedido (4)',
    'UPDATE Cursos SET DiasTotales = 3 WHERE Nombre = ''2090-91''', 'mas dias solicitados');
CALL pruebaAcepta('RN-11', 'Pedir justo los 6 días del curso',
    'UPDATE DiasAsuntosPersonales SET DiasSolicitados = 6 WHERE Inspector = 9002 AND Curso = ''2090-91''');
CALL pruebaError('CHECK', 'Días solicitados negativos',
    'UPDATE DiasAsuntosPersonales SET DiasSolicitados = -1 WHERE Inspector = 9002 AND Curso = ''2090-91''',
    'ch_dap_dias');
CALL pruebaError('CHECK', 'Nombre de curso con formato incorrecto',
    'INSERT INTO Cursos (Nombre, DiasTotales, TarifaKm, PlusAlmuerzo) VALUES (''2090/91'', 6, 0.24, 20)',
    'ch_cursos_formato');

-- =====================================================================
-- RN-12 · Hora de llegada al domicilio solo en el último desplazamiento
-- =====================================================================
CALL pruebaError('RN-12', 'Llegada al domicilio en el 1.er desplazamiento del día',
    'UPDATE Desplazamientos SET HoraLlegadaDomicilio = ''12:00'' WHERE oid_Visita = 32001', 'ultimo desplazamiento');

-- =====================================================================
-- RN-13 · Profesor responsable del centro
-- =====================================================================
CALL pruebaError('RN-13', 'Responsable de un centro en el que no trabaja',
    'UPDATE Profesores SET CentroResponsable = 901 WHERE oid_Persona = 9008', 'trabajar en ese centro');
CALL pruebaError('RN-13 (AK)', 'Segundo responsable del mismo centro',
    'UPDATE Profesores SET Centro = 901, CentroResponsable = 901 WHERE oid_Persona = 9008', 'Duplicate');

-- =====================================================================
-- RN-14 · Si la cita no está Concertada, Prioridad es nula
-- =====================================================================
CALL pruebaError('RN-14', 'Cita PendienteDeRevision con prioridad',
    'INSERT INTO Citas (Titulo, TextoSolicitud, Procedencia, Prioridad, Tutor, Alumno)
     VALUES (''Prueba'', ''Con prioridad'', ''Llamada'', ''alta'', 9005, 9004)', 'Prioridad');

-- =====================================================================
-- Integridad · HoraInicio < HoraFin
-- =====================================================================
CALL pruebaError('Integridad (CHECK)', 'Visita que acaba antes de empezar',
    'UPDATE Visitas SET HoraFin = ''08:00'' WHERE oid_Visita = 32003', 'chVisitasHorasInicioFin');
CALL pruebaError('Integridad (CHECK)', 'Tarea que acaba antes de empezar',
    'UPDATE Tareas SET HoraFin = ''12:00'' WHERE oid_Tarea = 32501', 'chTareasHorasInicioFin');

-- =====================================================================
-- Claves · AK y FK
-- =====================================================================
CALL pruebaError('AK', 'Dos personas con el mismo DNI',
    'INSERT INTO Personas (DNI, Nombre, Apellidos) VALUES (''90000002B'', ''Repe'', ''Tido'')', 'Duplicate');
CALL pruebaError('FK', 'Alumno de un centro que no existe',
    'INSERT INTO Alumnos (oid_Persona, Centro) VALUES (9006, 99999)', 'foreign key');

-- =====================================================================
-- RESULTADOS
-- =====================================================================
SELECT Num, Regla, Prueba, Resultado, Detalle FROM ResultadosPruebas ORDER BY Num;
SELECT Resultado, COUNT(*) AS Pruebas FROM ResultadosPruebas GROUP BY Resultado;

-- Se deshacen todos los datos de prueba
ROLLBACK;

DROP PROCEDURE IF EXISTS pruebaError;
DROP PROCEDURE IF EXISTS pruebaAcepta;
DROP PROCEDURE IF EXISTS pruebaValor;
