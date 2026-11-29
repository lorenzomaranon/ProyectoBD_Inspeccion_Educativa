-- Escenario de prueba 2: Una familia pide cita y el caso acaba en una visita
-- Ejecutar sobre una base de datos recien creada: 00, 01, 03, 04 y despues este fichero (sin 02_poblar_inserts).

USE inspeccion_educativa;

-- Fecha fija del escenario: 30-11-2026. Asi RN-04 (citas en el pasado) da siempre
-- el mismo resultado, se ejecute el dia que se ejecute.
SET timestamp = UNIX_TIMESTAMP('2026-11-30 10:00:00');

INSERT INTO Zonas VALUES (2, 'Sierra de Cádiz'), (3, 'Campo de Gibraltar');
INSERT INTO CentrosEducativos VALUES
    (201, 'IES Mirador de la Peña', 2, 'Calle Ficticia 12, Arcos',     'baja', 65),
    (202, 'CEIP Pinsapar',          2, 'Calle Ficticia 3, Grazalema', 'baja', 130);
INSERT INTO Personas VALUES
    (1, '00000001R', 'Carmen', 'Soto Lara'),     (2, '00000002W', 'Javier', 'Mena Prieto'),
    (3, '00000003A', 'Raúl',   'Ortiz Peña'),    (4, '00000004G', 'Marta',  'Ruiz Domínguez'),
    (5, '00000005M', 'Hugo',   'Gil Ruiz'),      (6, '00000006Y', 'Elena',  'Cano Ortega'),
    (7, '00000007F', 'Noa',    'Cruz Cano'),     (8, '00000008P', 'Andrés', 'Vega Romero');
INSERT INTO Inspectores VALUES (1, TRUE, 2), (2, FALSE, 2), (3, FALSE, 3);
INSERT INTO Alumnos VALUES (5, 201), (7, 201);
INSERT INTO Profesores VALUES (6, 201, 201), (8, 201, NULL);
INSERT INTO AsignaturasProfesor VALUES (6, 'Lengua'), (8, 'Matemáticas');
INSERT INTO TutoresLegales VALUES (4), (6);
INSERT INTO Tutelas VALUES (4, 5, 'Madre'), (6, 7, 'Madre');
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

-- 2.1 Marta: Solicita la cita por el portal
CALL probar('2.1', 'RC-06, RC-15', 'Solicita la cita por el portal', FALSE,
  'INSERT INTO Citas (Num_solicitud, Titulo, TextoSolicitud, Procedencia, Tutor, Alumno) VALUES (1,''Posible acoso'',''Mi hijo cuenta que se siente humillado en clase'',''Portal_Citas'',4,5)');

-- 2.2 Marta: Adjunta dos documentos
CALL probar('2.2', 'RI-12', 'Adjunta dos documentos', FALSE,
  'INSERT INTO DocumentosCita VALUES (1,''relato.pdf''), (1,''correos.pdf'')');

-- 2.3 Marta: Intenta pedir cita sobre Noa, que no es su hija
CALL probar('2.3', 'RN-09', 'Intenta pedir cita sobre Noa, que no es su hija', TRUE,
  'INSERT INTO Citas (Titulo, TextoSolicitud, Procedencia, Tutor, Alumno) VALUES (''Consulta'',''x'',''Portal_Citas'',4,7)');

-- 2.4 Conserjería: Intenta ponerle prioridad antes de concertarla
CALL probar('2.4', 'RN-14', 'Intenta ponerle prioridad antes de concertarla', TRUE,
  'UPDATE Citas SET Prioridad=''alta'' WHERE Num_solicitud=1');

-- 2.5 Conserjería: Intenta concertarla sin inspector
CALL probar('2.5', 'RN-10', 'Intenta concertarla sin inspector', TRUE,
  'UPDATE Citas SET Estado=''Concertada'', Fecha=''2026-12-10'', Hora=''10:00'' WHERE Num_solicitud=1');

-- 2.6 Conserjería: Intenta concertarla en una fecha ya pasada
CALL probar('2.6', 'RN-04', 'Intenta concertarla en una fecha ya pasada', TRUE,
  'UPDATE Citas SET Estado=''Concertada'', Fecha=''2026-01-15'', Hora=''10:00'', Inspector=2 WHERE Num_solicitud=1');

-- 2.7 Conserjería: Concierta la cita con Javier el 10/12 a las 10:00
CALL probar('2.7', 'RC-07', 'Concierta la cita con Javier el 10/12 a las 10:00', FALSE,
  'UPDATE Citas SET Estado=''Concertada'', Fecha=''2026-12-10'', Hora=''10:00'', Inspector=2 WHERE Num_solicitud=1');

-- 2.8 Javier: Asigna prioridad urgente a la cita
CALL probar('2.8', 'RC-03', 'Asigna prioridad urgente a la cita', FALSE,
  'UPDATE Citas SET Prioridad=''urgente'' WHERE Num_solicitud=1');

-- 2.9 Javier: Redacta una anotación sobre el instituto
CALL probar('2.9', 'RI-13', 'Redacta una anotación sobre el instituto', FALSE,
  'INSERT INTO Anotaciones (Fecha, Titulo, Descripcion, Prioridad, Inspector, Centro) VALUES (''2026-12-10'',''Convivencia'',''La familia aporta indicios'',''alta'',2,201)');

-- 2.10 Carmen: Asigna a Raúl, de otra zona, una visita al instituto
CALL probar('2.10', 'Glosario, RC-05', 'Asigna a Raúl, de otra zona, una visita al instituto', TRUE,
  'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES (''2026-12-14'',''09:00'',''11:00'',''Pendiente'',3,1,201)');

-- 2.11 Carmen: Asigna a Javier una visita a la misma hora que su cita
CALL probar('2.11', 'Sin regla', 'Asigna a Javier una visita a la misma hora que su cita', TRUE,
  'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES (''2026-12-10'',''09:30'',''11:00'',''Pendiente'',2,1,201)');

-- 2.12 Carmen: Programa la visita a Javier el 11/12
CALL probar('2.12', 'RC-05, RC-09', 'Programa la visita a Javier el 11/12', FALSE,
  'INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES (''2026-12-11'',''09:00'',''13:00'',''Pendiente'',2,1,201)');
SET @v1 = LASTVAL(seqActividad);

-- 2.13 Javier: Realiza la visita
CALL probar('2.13', 'RC-11', 'Realiza la visita', FALSE,
  'UPDATE Visitas SET Estado=''Finalizada'' WHERE oid_Visita=@v1');

-- 2.14 Javier: Registra el desplazamiento: llegada a las 14:40
CALL probar('2.14', 'RN-01', 'Registra el desplazamiento: llegada a las 14:40', FALSE,
  'INSERT INTO Desplazamientos (oid_Visita, HoraSalida, HoraLlegadaDomicilio) VALUES (@v1,''07:45'',''14:40'')');

-- 2.15 Sistema: Genera la dieta
CALL probar('2.15', 'RN-02', 'Genera la dieta', FALSE,
  'INSERT INTO Dietas (oid_Visita) VALUES (@v1)');

-- 2.16 Sistema: Comprueba el plus con llegada a las 14:40
CALL comprobar('2.16', 'RN-02', 'Comprueba el plus con llegada a las 14:40', '0',
  (SELECT Almuerzo FROM Dietas WHERE oid_Visita=@v1));

-- 2.17 Javier: Corrige la hora de llegada a las 15:20
CALL probar('2.17', 'RN-02', 'Corrige la hora de llegada a las 15:20', FALSE,
  'UPDATE Desplazamientos SET HoraLlegadaDomicilio=''15:20'' WHERE oid_Visita=@v1');

-- 2.18 Sistema: Comprueba el plus tras la corrección
CALL comprobar('2.18', 'RN-02', 'Comprueba el plus tras la corrección', '1',
  (SELECT Almuerzo FROM Dietas WHERE oid_Visita=@v1));

-- 2.19 Carmen: Consulta el importe
CALL comprobar('2.19', 'RN-01, RC-01', 'Consulta el importe', '35.60',
  (SELECT CAST(SUM(COALESCE(d.Km, c.KmDesdeCadiz) * cu.TarifaKm + IF(di.Almuerzo, cu.PlusAlmuerzo, 0)) AS DECIMAL(8,2))
    FROM Visitas v
    JOIN CentrosEducativos c ON c.Identificacion = v.Centro
    JOIN Desplazamientos d ON d.oid_Visita = v.oid_Visita
    JOIN Dietas di ON di.oid_Visita = d.oid_Visita
    JOIN Cursos cu ON cu.Nombre = '2026-27'
   WHERE v.Responsable = 2 AND v.Fecha = '2026-12-11'));

-- 2.20 Javier: Escribe el informe con prioridad alta
CALL probar('2.20', 'RI-17', 'Escribe el informe con prioridad alta', FALSE,
  'INSERT INTO Informes VALUES (@v1,''alta'',''Activar el protocolo del centro'')');

-- 2.21 Sistema: Actualiza la prioridad del instituto
CALL comprobar('2.21', 'RN-03, RC-17', 'Actualiza la prioridad del instituto', 'alta',
  (SELECT Prioridad FROM CentrosEducativos WHERE Identificacion=201));

-- 2.22 Marta: Consulta el estado de su cita
CALL comprobar('2.22', 'RC-14', 'Consulta el estado de su cita', 'Concertada',
  (SELECT Estado FROM Citas WHERE Num_solicitud=1 AND Tutor=4));

-- 2.23 Javier: Pide 3 días de asuntos personales
CALL probar('2.23', 'RI-20', 'Pide 3 días de asuntos personales', FALSE,
  'INSERT INTO DiasAsuntosPersonales (Inspector, Curso, DiasSolicitados) VALUES (2,''2026-27'',3)');

-- 2.24 Javier: Consulta los días que le quedan
CALL comprobar('2.24', 'RC-02', 'Consulta los días que le quedan', '1',
  (SELECT c.DiasTotales - d.DiasSolicitados FROM DiasAsuntosPersonales d JOIN Cursos c ON c.Nombre=d.Curso WHERE d.Inspector=2));

-- 2.25 Javier: Intenta subir la solicitud a 5 días
CALL probar('2.25', 'RN-11', 'Intenta subir la solicitud a 5 días', TRUE,
  'UPDATE DiasAsuntosPersonales SET DiasSolicitados=5 WHERE Inspector=2');

-- 2.26 Centro: Intenta hacer a Elena responsable de otro colegio
CALL probar('2.26', 'RN-13', 'Intenta hacer a Elena responsable de otro colegio', TRUE,
  'UPDATE Profesores SET CentroResponsable=202 WHERE oid_Persona=6');

-- 2.27 Centro: Intenta nombrar un segundo responsable en el instituto
CALL probar('2.27', 'RN-13', 'Intenta nombrar un segundo responsable en el instituto', TRUE,
  'UPDATE Profesores SET CentroResponsable=201 WHERE oid_Persona=8');

-- Informe de resultados
SELECT * FROM ResultadosPrueba ORDER BY CAST(SUBSTRING_INDEX(Paso, '.', -1) AS UNSIGNED);
SELECT Resultado, COUNT(*) AS Total FROM ResultadosPrueba GROUP BY Resultado;

DROP PROCEDURE probar;
DROP PROCEDURE comprobar;
SET timestamp = DEFAULT;
