-- Escenario de prueba 1: Una jornada con dos centros y regreso a casa a las 16:00
-- Ejecutar sobre una base de datos recien creada: 00, 01, 03, 04 y despues este fichero (sin 02_poblar_inserts).

USE inspeccion_educativa;

INSERT INTO Zonas VALUES (1, 'Bahía de Cádiz');
INSERT INTO CentrosEducativos VALUES
    (101, 'IES Bahía Azul',    1, 'Calle Ficticia 1, San Fernando', 'media', 15),
    (102, 'CEIP Las Salinas',  1, 'Calle Ficticia 2, Puerto Real',  'baja',  16);
INSERT INTO Personas VALUES (1, '00000001R', 'Carmen', 'Soto Lara'), (2, '00000002W', 'Lucía', 'Prado Gil');
INSERT INTO Inspectores VALUES (1, TRUE, 1), (2, FALSE, 1);
INSERT INTO Cursos VALUES ('2026-27', 4, 0.24, 20);

DELIMITER //

CREATE OR REPLACE PROCEDURE probar(IN pPaso VARCHAR(6), IN pRegla VARCHAR(30), IN pDesc VARCHAR(200),
                                   IN pDebeRechazar BOOLEAN, IN pSql TEXT)
BEGIN
    DECLARE vError TEXT DEFAULT NULL;
    -- Lo que debe rechazarse va en una transaccion que se deshace, para no ensuciar los datos
    IF pDebeRechazar THEN START TRANSACTION; END IF;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            GET DIAGNOSTICS CONDITION 1 vError = MESSAGE_TEXT;
        EXECUTE IMMEDIATE pSql;
    END;
    IF pDebeRechazar THEN ROLLBACK; END IF;
    INSERT INTO ResultadosPrueba VALUES (pPaso, pRegla, pDesc,
        IF(pDebeRechazar, 'Rechazado', 'Aceptado'),
        IF(vError IS NULL, 'Aceptado', CONCAT('Rechazado: ', vError)),
        IF(pDebeRechazar = (vError IS NOT NULL), 'OK', 'FALLA'));
END//

CREATE OR REPLACE PROCEDURE comprobar(IN pPaso VARCHAR(6), IN pRegla VARCHAR(30), IN pDesc VARCHAR(200),
                                      IN pEsperado VARCHAR(100), IN pObtenido VARCHAR(100))
BEGIN
    INSERT INTO ResultadosPrueba VALUES (pPaso, pRegla, pDesc, pEsperado, COALESCE(pObtenido, 'NULL'),
        IF(pEsperado <=> pObtenido, 'OK', 'FALLA'));
END//

DELIMITER ;

CREATE OR REPLACE TEMPORARY TABLE ResultadosPrueba (
    Paso VARCHAR(6), Regla VARCHAR(30), Descripcion VARCHAR(200),
    Esperado VARCHAR(100), Obtenido VARCHAR(300), Resultado VARCHAR(5));

-- 1.1 Carmen: Asigna la visita al IES Bahía Azul
CALL probar('1.1', 'RI-16', 'Asigna la visita al IES Bahía Azul', FALSE,
  'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES (''2026-12-09'',''09:00'',''11:00'',''Pendiente'',2,1,101)');
SET @v1 = LASTVAL(seqActividad);

-- 1.2 Carmen: Asigna la visita al CEIP Las Salinas
CALL probar('1.2', 'RI-16', 'Asigna la visita al CEIP Las Salinas', FALSE,
  'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES (''2026-12-09'',''12:00'',''14:30'',''Pendiente'',2,1,102)');
SET @v2 = LASTVAL(seqActividad);

-- 1.3 Carmen: Asigna una tarea por la tarde
CALL probar('1.3', 'RI-15', 'Asigna una tarea por la tarde', FALSE,
  'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe) VALUES (''2026-12-09'',''17:00'',''18:00'',''Redactar informes'',2,1)');

-- 1.4 Lucía: Intenta asignarse una tarea firmando como jefa
CALL probar('1.4', 'RN-08', 'Intenta asignarse una tarea firmando como jefa', TRUE,
  'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe) VALUES (''2026-12-09'',''19:00'',''20:00'',''Archivo'',2,2)');

-- 1.5 Carmen: Intenta añadir una tarea a las 10:00, durante la primera visita
CALL probar('1.5', 'RN-05', 'Intenta añadir una tarea a las 10:00, durante la primera visita', TRUE,
  'INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe) VALUES (''2026-12-09'',''10:00'',''10:30'',''Llamadas'',2,1)');

-- 1.6 Lucía: Intenta registrar el desplazamiento antes de hacer la visita
CALL probar('1.6', 'RN-06', 'Intenta registrar el desplazamiento antes de hacer la visita', TRUE,
  'INSERT INTO Desplazamientos (oid_Visita, HoraSalida) VALUES (@v1,''08:30'')');

-- 1.7 Lucía: Intenta escribir el informe antes de hacer la visita
CALL probar('1.7', 'RN-06', 'Intenta escribir el informe antes de hacer la visita', TRUE,
  'INSERT INTO Informes VALUES (@v1,''media'',''Borrador'')');

-- 1.8 Lucía: Termina la primera visita
CALL probar('1.8', 'RC-11', 'Termina la primera visita', FALSE,
  'UPDATE Visitas SET Estado=''Finalizada'' WHERE oid_Visita=@v1');

-- 1.9 Lucía: Intenta devolver la visita finalizada a Pendiente (una visita finalizada no puede cambiar de estado)
CALL probar('1.9', 'RN-07', 'Intenta devolver la visita finalizada a Pendiente', TRUE,
  'UPDATE Visitas SET Estado=''Pendiente'' WHERE oid_Visita=@v1');

-- 1.10 Lucía: Registra el primer desplazamiento: sale de Cádiz
CALL probar('1.10', 'RN-01', 'Registra el primer desplazamiento: sale de Cádiz', FALSE,
  'INSERT INTO Desplazamientos (oid_Visita, HoraSalida) VALUES (@v1,''08:30'')');

-- 1.11 Lucía: Rellena el informe de la primera visita
CALL probar('1.11', 'RI-17', 'Rellena el informe de la primera visita', FALSE,
  'INSERT INTO Informes VALUES (@v1,''media'',''Documentación en regla'')');

-- 1.12 Lucía: Intenta alargar la primera visita hasta las 12:15
CALL probar('1.12', 'RN-05', 'Intenta alargar la primera visita hasta las 12:15', TRUE,
  'UPDATE Visitas SET HoraFin=''12:15'' WHERE oid_Visita=@v1');

-- 1.13 Lucía: Termina la segunda visita
CALL probar('1.13', 'RC-11', 'Termina la segunda visita', FALSE,
  'UPDATE Visitas SET Estado=''Finalizada'' WHERE oid_Visita=@v2');

-- 1.14 Lucía: Registra el tramo entre centros y la llegada a casa a las 16:00
CALL probar('1.14', 'RN-01, RN-12', 'Registra el tramo entre centros y la llegada a casa a las 16:00', FALSE,
  'INSERT INTO Desplazamientos (oid_Visita, HoraSalida, HoraLlegadaDomicilio, Origen, Km) VALUES (@v2,''11:15'',''16:00'',''IES Bahía Azul'',9)');

-- 1.15 Lucía: Intenta poner hora de llegada también al primer desplazamiento
CALL probar('1.15', 'RN-12', 'Intenta poner hora de llegada también al primer desplazamiento', TRUE,
  'UPDATE Desplazamientos SET HoraLlegadaDomicilio=''11:10'' WHERE oid_Visita=@v1');

-- 1.16 Sistema: Genera la dieta del primer desplazamiento
CALL probar('1.16', 'RN-02', 'Genera la dieta del primer desplazamiento', FALSE,
  'INSERT INTO Dietas (oid_Visita) VALUES (@v1)');

-- 1.17 Sistema: Genera la dieta del segundo; se envía Almuerzo = falso a propósito
CALL probar('1.17', 'RN-02', 'Genera la dieta del segundo; se envía Almuerzo = falso a propósito', FALSE,
  'INSERT INTO Dietas VALUES (@v2, FALSE)');

-- 1.18 Sistema: Comprueba el plus de almuerzo
CALL comprobar('1.18', 'RN-02', 'Comprueba el plus de almuerzo', '1',
  (SELECT Almuerzo FROM Dietas WHERE oid_Visita=@v2));

-- 1.19 Lucía: Rellena el informe de la segunda visita
CALL probar('1.19', 'RI-17', 'Rellena el informe de la segunda visita', FALSE,
  'INSERT INTO Informes VALUES (@v2,''alta'',''Deficiencias en las instalaciones'')');

-- 1.20 Carmen: Consulta el importe del día
CALL comprobar('1.20', 'RN-01, RC-01', 'Consulta el importe del día', '25.76',
  (SELECT CAST(SUM(COALESCE(d.Km, c.KmDesdeCadiz) * cu.TarifaKm + IF(di.Almuerzo, cu.PlusAlmuerzo, 0)) AS DECIMAL(8,2))
    FROM Visitas v
    JOIN CentrosEducativos c ON c.Identificacion = v.Centro
    JOIN Desplazamientos d ON d.oid_Visita = v.oid_Visita
    JOIN Dietas di ON di.oid_Visita = d.oid_Visita
    JOIN Cursos cu ON cu.Nombre = '2026-27'
   WHERE v.Responsable = 2 AND v.Fecha = '2026-12-09'));

-- 1.21 Sistema: Actualiza la prioridad del CEIP Las Salinas
CALL comprobar('1.21', 'RN-03, RC-17', 'Actualiza la prioridad del CEIP Las Salinas', 'alta',
  (SELECT Prioridad FROM CentrosEducativos WHERE Identificacion=102));

-- Informe de resultados
SELECT * FROM ResultadosPrueba ORDER BY CAST(SUBSTRING_INDEX(Paso, '.', -1) AS UNSIGNED);
SELECT Resultado, COUNT(*) AS Total FROM ResultadosPrueba GROUP BY Resultado;

DROP PROCEDURE probar;
DROP PROCEDURE comprobar;
