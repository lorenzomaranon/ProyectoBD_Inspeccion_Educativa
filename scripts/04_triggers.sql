USE inspeccion_educativa;

DELIMITER //

CREATE TRIGGER trVisitasSolapamientoIns BEFORE INSERT ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, NULL, NULL);
END//

CREATE TRIGGER trVisitasSolapamientoUpd BEFORE UPDATE ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, OLD.oid_Visita, NULL, NULL);
END//

CREATE TRIGGER trTareasSolapamientoIns BEFORE INSERT ON Tareas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, NULL, NULL);
END//

CREATE TRIGGER trTareasSolapamientoUpd BEFORE UPDATE ON Tareas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, OLD.oid_Tarea, NULL);
END//

CREATE TRIGGER trDesplazamientosIns BEFORE INSERT ON Desplazamientos
FOR EACH ROW
BEGIN
    CALL comprobarDesplazamiento(NEW.oid_Visita, NEW.HoraLlegadaDomicilio);
END//

CREATE TRIGGER trDesplazamientosUpd BEFORE UPDATE ON Desplazamientos
FOR EACH ROW
BEGIN
    CALL comprobarDesplazamiento(NEW.oid_Visita, NEW.HoraLlegadaDomicilio);
END//

-- RN-07: una visita Finalizada ya no puede cambiar de estado (si hay que volver
-- al centro, se programa una visita nueva). Cubre tambien que una visita con
-- informe o desplazamiento siga Finalizada.
CREATE TRIGGER trVisitasEstado BEFORE UPDATE ON Visitas
FOR EACH ROW
BEGIN
    IF OLD.Estado = 'Finalizada' AND NEW.Estado <> OLD.Estado THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-07: una visita finalizada no puede cambiar de estado';
    END IF;
END//

-- Un informe solo puede existir sobre una visita Finalizada.
CREATE TRIGGER trInformesVisitaFinalizadaIns BEFORE INSERT ON Informes
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Visitas
                    WHERE oid_Visita = NEW.oid_Visita AND Estado = 'Finalizada') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-06: El informe solo puede asociarse a una visita Finalizada';
    END IF;
END//

CREATE TRIGGER trInformesVisitaFinalizadaUpd BEFORE UPDATE ON Informes
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Visitas
                    WHERE oid_Visita = NEW.oid_Visita AND Estado = 'Finalizada') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-06: El informe solo puede asociarse a una visita Finalizada';
    END IF;
END//

-- RN-02: Almuerzo = la llegada al domicilio es posterior a las 15:00.
-- Lo calcula el sistema; lo que se escriba a mano en Almuerzo se ignora.
CREATE TRIGGER trDietasAlmuerzoIns BEFORE INSERT ON Dietas
FOR EACH ROW
BEGIN
    SET NEW.Almuerzo = COALESCE(
        (SELECT HoraLlegadaDomicilio > '15:00:00'
           FROM Desplazamientos WHERE oid_Visita = NEW.oid_Visita), FALSE);
END//

CREATE TRIGGER trDietasAlmuerzoUpd BEFORE UPDATE ON Dietas
FOR EACH ROW
BEGIN
    SET NEW.Almuerzo = COALESCE(
        (SELECT HoraLlegadaDomicilio > '15:00:00'
           FROM Desplazamientos WHERE oid_Visita = NEW.oid_Visita), FALSE);
END//

-- Si cambia la hora de llegada, se recalcula el almuerzo de su dieta.
CREATE TRIGGER trDesplazamientosAlmuerzo AFTER UPDATE ON Desplazamientos
FOR EACH ROW
BEGIN
    UPDATE Dietas
       SET Almuerzo = COALESCE(NEW.HoraLlegadaDomicilio > '15:00:00', FALSE)
     WHERE oid_Visita = NEW.oid_Visita;
END//

CREATE TRIGGER trDAPDiasIns BEFORE INSERT ON DiasAsuntosPersonales
FOR EACH ROW
BEGIN
    CALL comprobarDiasSolicitados(NEW.Curso, NEW.DiasSolicitados);
END//

CREATE TRIGGER trDAPDiasUpd BEFORE UPDATE ON DiasAsuntosPersonales
FOR EACH ROW
BEGIN
    CALL comprobarDiasSolicitados(NEW.Curso, NEW.DiasSolicitados);
END//

-- R-10 (desde Cursos): no se pueden bajar los DiasTotales por debajo de lo ya solicitado.
CREATE TRIGGER trCursosDiasTotales BEFORE UPDATE ON Cursos
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM DiasAsuntosPersonales
                WHERE Curso = OLD.Nombre AND DiasSolicitados > NEW.DiasTotales) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-11: hay inspectores con mas dias solicitados que los nuevos DiasTotales';
    END IF;
END//

CREATE TRIGGER trVisitasJefeIns BEFORE INSERT ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarJefe(NEW.Jefe);
END//

CREATE TRIGGER trVisitasJefeUpd BEFORE UPDATE ON Visitas
FOR EACH ROW
BEGIN
    IF NOT (NEW.Jefe <=> OLD.Jefe) THEN
        CALL comprobarJefe(NEW.Jefe);
    END IF;
END//

CREATE TRIGGER trTareasJefeIns BEFORE INSERT ON Tareas
FOR EACH ROW
BEGIN
    CALL comprobarJefe(NEW.Jefe);
END//

CREATE TRIGGER trTareasJefeUpd BEFORE UPDATE ON Tareas
FOR EACH ROW
BEGIN
    IF NOT (NEW.Jefe <=> OLD.Jefe) THEN
        CALL comprobarJefe(NEW.Jefe);
    END IF;
END//

DELIMITER ;

-- RN-09: solo un tutor legal del alumno puede solicitar la cita.
DELIMITER //

CREATE OR REPLACE TRIGGER trCitasTutelasIns
BEFORE INSERT ON Citas
FOR EACH ROW
BEGIN
    CALL comprobarTutorAlumno(NEW.Tutor, NEW.Alumno);
END //

DELIMITER ;

-- Otro para el UPDATE (RN-09): solo comprueba si cambia el 'Tutor' o el 'Alumno':
DELIMITER //

CREATE OR REPLACE TRIGGER trCitasTutelasUpd
BEFORE UPDATE ON Citas
FOR EACH ROW
BEGIN -- 2 filtros:
    -- Ha habido alguna modificacion de tutor o alumno? sino no se hace nada.
    IF NOT (NEW.Tutor <=> OLD.Tutor AND NEW.Alumno <=> OLD.Alumno) THEN
        -- existe esa tutela? -> lo comprueba el procedimiento:
        CALL comprobarTutorAlumno(NEW.Tutor, NEW.Alumno);
    END IF;
END //

DELIMITER ;

-- RN-04: El sistema debe evitar que se asigne a una cita una fecha anterior a la actual.
DELIMITER //
CREATE OR REPLACE TRIGGER trCitasFechasIns
BEFORE INSERT ON Citas
FOR EACH ROW
BEGIN   
    CALL comprobarCitaFechaPasada(NEW.Fecha, NEW.Hora);
END //

DELIMITER ;

-- Otro para el UPDATE (RN-04): solo comprueba si cambia la 'Fecha' o la 'Hora':
DELIMITER //
CREATE OR REPLACE TRIGGER trCitasFechasUpd
BEFORE UPDATE ON Citas
FOR EACH ROW
BEGIN   
    -- Comprobamos si la fecha u hora han sido modificadas:
    IF NOT (NEW.Fecha <=> OLD.Fecha AND NEW.Hora <=> OLD.Hora) THEN
        CALL comprobarCitaFechaPasada(NEW.Fecha, NEW.Hora);
    END IF;
END //

DELIMITER ;
-- -----------------------------------------------------------------------------------------------------------------------

-- RN-13: el profesor responsable de un centro trabaja en ese mismo centro.
DELIMITER //

CREATE TRIGGER trProfesoresResponsableIns BEFORE INSERT ON Profesores
FOR EACH ROW
BEGIN
    IF NEW.CentroResponsable IS NOT NULL AND NEW.CentroResponsable <> NEW.Centro THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-13: el profesor responsable debe trabajar en ese centro';
    END IF;
END//

CREATE TRIGGER trProfesoresResponsableUpd BEFORE UPDATE ON Profesores
FOR EACH ROW
BEGIN
    IF NEW.CentroResponsable IS NOT NULL AND NEW.CentroResponsable <> NEW.Centro THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-13: el profesor responsable debe trabajar en ese centro';
    END IF;
END//

DELIMITER ;

-- =====================================================================
-- RN-03: la prioridad de un centro la calcula el sistema (fPrioridadCentro).
-- Lo que se escriba a mano en CentrosEducativos.Prioridad se ignora, y se
-- recalcula cada vez que cambia una anotacion, cita o informe del centro.
-- =====================================================================
DELIMITER //

CREATE TRIGGER trCentrosPrioridadIns BEFORE INSERT ON CentrosEducativos
FOR EACH ROW
BEGIN
    SET NEW.Prioridad = fPrioridadCentro(NEW.Identificacion);
END//

CREATE TRIGGER trCentrosPrioridadUpd BEFORE UPDATE ON CentrosEducativos
FOR EACH ROW
BEGIN
    SET NEW.Prioridad = fPrioridadCentro(NEW.Identificacion);
END//

-- Anotaciones
CREATE TRIGGER trAnotacionesPrioridadIns AFTER INSERT ON Anotaciones
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro(NEW.Centro);
END//

CREATE TRIGGER trAnotacionesPrioridadUpd AFTER UPDATE ON Anotaciones
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro(NEW.Centro);
    IF OLD.Centro <> NEW.Centro THEN
        CALL actualizarPrioridadCentro(OLD.Centro);
    END IF;
END//

CREATE TRIGGER trAnotacionesPrioridadDel AFTER DELETE ON Anotaciones
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro(OLD.Centro);
END//

-- Citas (el centro es el del alumno)
CREATE TRIGGER trCitasPrioridadIns AFTER INSERT ON Citas
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Alumnos WHERE oid_Persona = NEW.Alumno));
END//

CREATE TRIGGER trCitasPrioridadUpd AFTER UPDATE ON Citas
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Alumnos WHERE oid_Persona = NEW.Alumno));
    IF OLD.Alumno <> NEW.Alumno THEN
        CALL actualizarPrioridadCentro((SELECT Centro FROM Alumnos WHERE oid_Persona = OLD.Alumno));
    END IF;
END//

CREATE TRIGGER trCitasPrioridadDel AFTER DELETE ON Citas
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Alumnos WHERE oid_Persona = OLD.Alumno));
END//

-- Informes (el centro es el de su visita)
CREATE TRIGGER trInformesPrioridadIns AFTER INSERT ON Informes
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Visitas WHERE oid_Visita = NEW.oid_Visita));
END//

CREATE TRIGGER trInformesPrioridadUpd AFTER UPDATE ON Informes
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Visitas WHERE oid_Visita = NEW.oid_Visita));
    IF OLD.oid_Visita <> NEW.oid_Visita THEN
        CALL actualizarPrioridadCentro((SELECT Centro FROM Visitas WHERE oid_Visita = OLD.oid_Visita));
    END IF;
END//

CREATE TRIGGER trInformesPrioridadDel AFTER DELETE ON Informes
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro((SELECT Centro FROM Visitas WHERE oid_Visita = OLD.oid_Visita));
END//

-- Si una visita cambia de centro, su informe pasa al otro centro.
CREATE TRIGGER trVisitasPrioridadCentro AFTER UPDATE ON Visitas
FOR EACH ROW
BEGIN
    IF OLD.Centro <> NEW.Centro THEN
        CALL actualizarPrioridadCentro(OLD.Centro);
        CALL actualizarPrioridadCentro(NEW.Centro);
    END IF;
END//

-- Al borrar una visita, su informe se borra en cascada (ON DELETE CASCADE), pero
-- en MariaDB las acciones de las claves ajenas no disparan los triggers de la
-- tabla hija: trInformesPrioridadDel no se ejecuta. Se recalcula aqui; en un
-- AFTER DELETE el informe ya se ha borrado.
CREATE TRIGGER trVisitasPrioridadDel AFTER DELETE ON Visitas
FOR EACH ROW
BEGIN
    CALL actualizarPrioridadCentro(OLD.Centro);
END//

-- Si un alumno cambia de centro, sus citas pasan al otro centro.
CREATE TRIGGER trAlumnosPrioridadCentro AFTER UPDATE ON Alumnos
FOR EACH ROW
BEGIN
    IF OLD.Centro <> NEW.Centro THEN
        CALL actualizarPrioridadCentro(OLD.Centro);
        CALL actualizarPrioridadCentro(NEW.Centro);
    END IF;
END//

DELIMITER ;

-- =====================================================================
-- RN-05 (desde Citas): una cita concertada es un instante en la agenda del
-- inspector; no puede caer dentro de una visita o tarea suya, ni coincidir
-- con otra cita.
-- RN-15: el responsable de una visita es un inspector de la zona del centro.
-- =====================================================================
DELIMITER //

CREATE TRIGGER trCitasSolapamientoIns BEFORE INSERT ON Citas
FOR EACH ROW
BEGIN
    IF NEW.Estado = 'Concertada' THEN
        CALL comprobarSolapamiento(NEW.Inspector, NEW.Fecha, NEW.Hora, NULL, NULL, NULL, NULL);
    END IF;
END//

CREATE TRIGGER trCitasSolapamientoUpd BEFORE UPDATE ON Citas
FOR EACH ROW
BEGIN
    IF NEW.Estado = 'Concertada' THEN
        CALL comprobarSolapamiento(NEW.Inspector, NEW.Fecha, NEW.Hora, NULL, NULL, NULL, OLD.Num_solicitud);
    END IF;
END//

CREATE TRIGGER trVisitasZonaIns BEFORE INSERT ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarZona(NEW.Responsable, NEW.Centro);
END//

-- Solo si cambia el responsable o el centro
CREATE TRIGGER trVisitasZonaUpd BEFORE UPDATE ON Visitas
FOR EACH ROW
BEGIN
    IF NOT (NEW.Responsable <=> OLD.Responsable AND NEW.Centro <=> OLD.Centro) THEN
        CALL comprobarZona(NEW.Responsable, NEW.Centro);
    END IF;
END//

DELIMITER ;
