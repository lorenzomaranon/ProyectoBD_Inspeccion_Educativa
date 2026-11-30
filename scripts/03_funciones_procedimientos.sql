USE inspeccion_educativa;

-- =====================================================================
-- Regla RN-05: no se solapan las actividades (Visitas y Tareas) ni las citas
-- concertadas de un mismo inspector en la misma fecha.
-- Junta visitas, tareas y citas del mismo inspector y día, y da error si alguna
-- empieza a la misma hora o se cruza con el intervalo. Si no tiene HoraFin, se
-- trata como un instante (solo su hora de inicio); las citas siempre son un
-- instante (solo su Hora). Que una acabe justo cuando empieza la otra no
-- cuenta como solape. En un UPDATE se excluye la propia fila.
-- Las visitas Rechazadas y las citas no concertadas no ocupan la agenda.
-- =====================================================================

DELIMITER //

-- pExcluirVisita / pExcluirTarea / pExcluirCita: id de la fila que se esta
-- modificando (para no compararla consigo misma en un UPDATE). NULL en un INSERT.
CREATE PROCEDURE comprobarSolapamiento(
    IN pResponsable INT,
    IN pFecha DATE,
    IN pInicio TIME,
    IN pFin TIME,
    IN pExcluirVisita SMALLINT,
    IN pExcluirTarea SMALLINT,
    IN pExcluirCita INT
)
BEGIN
    IF pResponsable IS NOT NULL AND pFecha IS NOT NULL THEN
        IF EXISTS (
            SELECT 1
            FROM (
                SELECT 'V' AS tipo, oid_Visita AS id, HoraInicio, HoraFin
                FROM Visitas
                WHERE Responsable = pResponsable AND Fecha = pFecha
                  AND Estado <> 'Rechazada'
                UNION ALL
                SELECT 'T', oid_Tarea, HoraInicio, HoraFin
                FROM Tareas
                WHERE Responsable = pResponsable AND Fecha = pFecha
                UNION ALL
                SELECT 'C', Num_solicitud, Hora, NULL
                FROM Citas
                WHERE Inspector = pResponsable AND Fecha = pFecha
                  AND Estado = 'Concertada'
            ) AS a
            WHERE NOT (a.tipo = 'V' AND a.id <=> pExcluirVisita)
              AND NOT (a.tipo = 'T' AND a.id <=> pExcluirTarea)
              AND NOT (a.tipo = 'C' AND a.id <=> pExcluirCita)
              AND (
                    a.HoraInicio = pInicio
                 OR (pInicio < COALESCE(a.HoraFin, a.HoraInicio)
                     AND a.HoraInicio < COALESCE(pFin, pInicio))
              )
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN-05: se solapa con otra actividad o cita del mismo inspector';
        END IF;
    END IF;
END//

-- RN-06 (parte Desplazamiento): solo hay desplazamiento si la visita está Finalizada.
-- RN-12: HoraLlegadaDomicilio solo en el ÚLTIMO desplazamiento del día del inspector.
CREATE PROCEDURE comprobarDesplazamiento(IN pVisita SMALLINT, IN pLlegada TIME)
BEGIN
    DECLARE vEstado VARCHAR(20);
    DECLARE vResp INT;
    DECLARE vFecha DATE;
    DECLARE vInicio TIME;

    SELECT Estado, Responsable, Fecha, HoraInicio
      INTO vEstado, vResp, vFecha, vInicio
      FROM Visitas WHERE oid_Visita = pVisita;

    IF vEstado <> 'Finalizada' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-06: solo una visita Finalizada puede tener desplazamiento';
    END IF;

    -- Otro desplazamiento del mismo inspector y día que choque con este:
    --  * si este tiene llegada: no puede haber uno posterior ni otro con llegada
    --  * aunque este no tenga llegada: no puede haber uno ANTERIOR con llegada
    IF vResp IS NOT NULL AND vFecha IS NOT NULL AND EXISTS (
        SELECT 1
          FROM Desplazamientos d JOIN Visitas v ON v.oid_Visita = d.oid_Visita
         WHERE v.Responsable = vResp AND v.Fecha = vFecha
           AND d.oid_Visita <> pVisita
           AND (   (pLlegada IS NOT NULL AND (v.HoraInicio > vInicio OR d.HoraLlegadaDomicilio IS NOT NULL))
                OR (d.HoraLlegadaDomicilio IS NOT NULL AND v.HoraInicio < vInicio))
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-12: HoraLlegadaDomicilio solo en el ultimo desplazamiento del dia';
    END IF;
END//

-- RN-15: el responsable de una visita debe ser un inspector de la zona del centro.
CREATE PROCEDURE comprobarZona(IN pResponsable INT, IN pCentro INT)
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM Inspectores i JOIN CentrosEducativos c ON c.Zona = i.Zona
         WHERE i.oid_Persona = pResponsable AND c.Identificacion = pCentro
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-15: el inspector responsable no es de la zona del centro';
    END IF;
END//

-- RN-11: El sistema debe evitar que un inspector solicite más días de asuntos personales de los que le corresponden.
CREATE PROCEDURE comprobarDiasSolicitados(IN pCurso VARCHAR(7), IN pDias INT)
BEGIN
    IF pDias > (SELECT DiasTotales FROM Cursos WHERE Nombre = pCurso) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-11: DiasSolicitados supera los DiasTotales del curso';
    END IF;
END//

-- RN: el inspector indicado como Jefe (quien asigna la actividad) en Visitas o Tareas debe tener esJefe = TRUE.
CREATE PROCEDURE comprobarJefe(IN pJefe INT)
BEGIN
    IF pJefe IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM Inspectores
         WHERE oid_Persona = pJefe AND esJefe = TRUE
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-08: el Jefe asignado no es jefe de inspeccion';
    END IF;
END//

DELIMITER ;

-- RN-09: solo un tutor legal del alumno puede solicitar la cita.
DELIMITER //
CREATE OR REPLACE PROCEDURE comprobarTutorAlumno(IN pTutor INT, IN pAlumno INT)
BEGIN
IF NOT EXISTS(SELECT 1 FROM Tutelas WHERE Tutor = pTutor and Alumno = pAlumno) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-09: solo un tutor legal del alumno puede solicitar la cita';
    END IF;
END//
DELIMITER ;

-- RN-04: El sistema debe evitar que se asigne a una cita una fecha y hora anterior a la actual.
DELIMITER //
CREATE OR REPLACE PROCEDURE comprobarCitaFechaPasada(IN pDate DATE, IN pTime TIME)
BEGIN   
    IF TIMESTAMP(pDate , pTime) < NOW() THEN 
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-04: no se puede concertar una cita anterior a la fecha y hora actuales';
    END IF;
END //
DELIMITER ;

-- RN-01: importe de la dieta de un desplazamiento.
--  * Origen NULL (primer desplazamiento, sale de Cadiz): usa KmDesdeCadiz del
--    centro de la visita madre.
--  * Origen NOT NULL: usa Km del tramo.
--  Importe = km * TarifaKm + PlusAlmuerzo (si Almuerzo es verdadero).
-- El curso se deduce de la fecha de la visita (empieza en septiembre:
-- 2026-12-09 -> '2026-27'). Devuelve NULL si no hay desplazamiento o curso.
DELIMITER //
CREATE OR REPLACE FUNCTION fImporteDieta(pVisita SMALLINT)
RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
    DECLARE vKm REAL;
    DECLARE vAlmuerzo BOOLEAN;
    DECLARE vFecha DATE;
    DECLARE vCurso VARCHAR(7);
    DECLARE vTarifa REAL;
    DECLARE vPlus REAL;

    SELECT IF(d.Origen IS NULL, c.KmDesdeCadiz, d.Km),
           COALESCE(di.Almuerzo, FALSE),
           v.Fecha
      INTO vKm, vAlmuerzo, vFecha
      FROM Desplazamientos d
      JOIN Visitas v ON v.oid_Visita = d.oid_Visita
      JOIN CentrosEducativos c ON c.Identificacion = v.Centro
      LEFT JOIN Dietas di ON di.oid_Visita = d.oid_Visita
     WHERE d.oid_Visita = pVisita;

    IF vKm IS NULL OR vFecha IS NULL THEN
        RETURN NULL;
    END IF;

    SET vCurso = IF(MONTH(vFecha) >= 9,
        CONCAT(YEAR(vFecha), '-', LPAD(MOD(YEAR(vFecha) + 1, 100), 2, '0')),
        CONCAT(YEAR(vFecha) - 1, '-', LPAD(MOD(YEAR(vFecha), 100), 2, '0')));

    SELECT TarifaKm, PlusAlmuerzo INTO vTarifa, vPlus
      FROM Cursos WHERE Nombre = vCurso;

    IF vTarifa IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN vKm * vTarifa + IF(vAlmuerzo, vPlus, 0);
END//
DELIMITER ;

-- RN-03: prioridad de un centro = media de las prioridades de sus anotaciones,
-- citas e informes (baja = 1, media = 2, alta = 3, urgente = 4), redondeada al
-- nivel mas proximo (un empate x,5 sube: 2,5 -> alta).
--  * Anotaciones: por su Centro.
--  * Citas: por el centro del alumno. Solo las concertadas tienen prioridad.
--  * Informes: por el centro de su visita.
-- Solo cuentan las que tienen prioridad. Sin ninguna, el centro es 'baja'.
DELIMITER //
CREATE OR REPLACE FUNCTION fPrioridadCentro(pCentro INT)
RETURNS ENUM('baja', 'media', 'alta', 'urgente')
READS SQL DATA
BEGIN
    DECLARE vMedia DECIMAL(6,4);

    SELECT AVG(FIELD(p.Prioridad, 'baja', 'media', 'alta', 'urgente'))
      INTO vMedia
      FROM (
            SELECT a.Prioridad FROM Anotaciones a
             WHERE a.Centro = pCentro
            UNION ALL
            SELECT c.Prioridad FROM Citas c
              JOIN Alumnos al ON al.oid_Persona = c.Alumno
             WHERE al.Centro = pCentro AND c.Prioridad IS NOT NULL
            UNION ALL
            SELECT i.Prioridad FROM Informes i
              JOIN Visitas v ON v.oid_Visita = i.oid_Visita
             WHERE v.Centro = pCentro AND i.Prioridad IS NOT NULL
           ) AS p;

    IF vMedia IS NULL THEN
        RETURN 'baja';
    END IF;
    RETURN ELT(ROUND(vMedia), 'baja', 'media', 'alta', 'urgente');
END//

-- RN-03: recalcula y guarda la prioridad de un centro.
CREATE OR REPLACE PROCEDURE actualizarPrioridadCentro(IN pCentro INT)
BEGIN
    IF pCentro IS NOT NULL THEN
        UPDATE CentrosEducativos
           SET Prioridad = fPrioridadCentro(pCentro)
         WHERE Identificacion = pCentro;
    END IF;
END//
DELIMITER ;
