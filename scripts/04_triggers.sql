USE inspeccion_educativa;

DELIMITER //

CREATE TRIGGER trVisitasSolapamientoIns BEFORE INSERT ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, NULL);
END//

CREATE TRIGGER trVisitasSolapamientoUpd BEFORE UPDATE ON Visitas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, OLD.oid_Visita, NULL);
END//

CREATE TRIGGER trTareasSolapamientoIns BEFORE INSERT ON Tareas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, NULL);
END//

CREATE TRIGGER trTareasSolapamientoUpd BEFORE UPDATE ON Tareas
FOR EACH ROW
BEGIN
    CALL comprobarSolapamiento(NEW.Responsable, NEW.Fecha, NEW.HoraInicio, NEW.HoraFin, NULL, OLD.oid_Tarea);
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
            SET MESSAGE_TEXT = 'El informe solo puede asociarse a una visita Finalizada';
    END IF;
END//

CREATE TRIGGER trInformesVisitaFinalizadaUpd BEFORE UPDATE ON Informes
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Visitas
                    WHERE oid_Visita = NEW.oid_Visita AND Estado = 'Finalizada') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El informe solo puede asociarse a una visita Finalizada';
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
