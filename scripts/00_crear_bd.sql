CREATE DATABASE IF NOT EXISTS inspeccion_educativa
 CHARACTER SET utf8mb4
 COLLATE utf8mb4_unicode_ci;

USE inspeccion_educativa;

-- Borrado en orden inverso al de creación (primero las hijas)
DROP TRIGGER IF EXISTS trVisitasJefeIns;
DROP TRIGGER IF EXISTS trVisitasJefeUpd;
DROP TRIGGER IF EXISTS trTareasJefeIns;
DROP TRIGGER IF EXISTS trTareasJefeUpd;
DROP PROCEDURE IF EXISTS comprobarJefe;
DROP TRIGGER IF EXISTS trProfesoresResponsableIns;
DROP TRIGGER IF EXISTS trProfesoresResponsableUpd;

DROP TRIGGER IF EXISTS trTareasSolapamientoUpd;
DROP TRIGGER IF EXISTS trTareasSolapamientoIns;
DROP TRIGGER IF EXISTS trVisitasSolapamientoUpd;
DROP TRIGGER IF EXISTS trVisitasSolapamientoIns;
DROP TRIGGER IF EXISTS trCitasSolapamientoIns;
DROP TRIGGER IF EXISTS trCitasSolapamientoUpd;
DROP PROCEDURE IF EXISTS comprobarSolapamiento;
DROP TRIGGER IF EXISTS trVisitasZonaIns;
DROP TRIGGER IF EXISTS trVisitasZonaUpd;
DROP PROCEDURE IF EXISTS comprobarZona;

DROP TRIGGER IF EXISTS trVisitasEstado;
DROP TRIGGER IF EXISTS trInformesVisitaFinalizadaIns;
DROP TRIGGER IF EXISTS trInformesVisitaFinalizadaUpd;
DROP TRIGGER IF EXISTS trDesplazamientosIns;
DROP TRIGGER IF EXISTS trDesplazamientosUpd;
DROP TRIGGER IF EXISTS trDesplazamientosAlmuerzo;
DROP TRIGGER IF EXISTS trDietasAlmuerzoIns;
DROP TRIGGER IF EXISTS trDietasAlmuerzoUpd;
DROP TRIGGER IF EXISTS trDAPDiasIns;
DROP TRIGGER IF EXISTS trDAPDiasUpd;
DROP TRIGGER IF EXISTS trCursosDiasTotales;
DROP PROCEDURE IF EXISTS comprobarDesplazamiento;
DROP PROCEDURE IF EXISTS comprobarDiasSolicitados;
DROP FUNCTION IF EXISTS fImporteDieta;

DROP TRIGGER IF EXISTS trCitasTutelasIns;
DROP TRIGGER IF EXISTS trCitasTutelasUpd;
DROP TRIGGER IF EXISTS trCitasFechasIns;
DROP TRIGGER IF EXISTS trCitasFechasUpd;
DROP PROCEDURE IF EXISTS comprobarTutorAlumno;
DROP PROCEDURE IF EXISTS comprobarCitaFechaPasada;

DROP TRIGGER IF EXISTS trCentrosPrioridadIns;
DROP TRIGGER IF EXISTS trCentrosPrioridadUpd;
DROP TRIGGER IF EXISTS trAnotacionesPrioridadIns;
DROP TRIGGER IF EXISTS trAnotacionesPrioridadUpd;
DROP TRIGGER IF EXISTS trAnotacionesPrioridadDel;
DROP TRIGGER IF EXISTS trCitasPrioridadIns;
DROP TRIGGER IF EXISTS trCitasPrioridadUpd;
DROP TRIGGER IF EXISTS trCitasPrioridadDel;
DROP TRIGGER IF EXISTS trInformesPrioridadIns;
DROP TRIGGER IF EXISTS trInformesPrioridadUpd;
DROP TRIGGER IF EXISTS trInformesPrioridadDel;
DROP TRIGGER IF EXISTS trVisitasPrioridadCentro;
DROP TRIGGER IF EXISTS trVisitasPrioridadDel;
DROP TRIGGER IF EXISTS trAlumnosPrioridadCentro;
DROP PROCEDURE IF EXISTS actualizarPrioridadCentro;
DROP FUNCTION IF EXISTS fPrioridadCentro;

DROP TABLE IF EXISTS Dietas;
DROP TABLE IF EXISTS Desplazamientos;
DROP TABLE IF EXISTS DiasAsuntosPersonales;
DROP TABLE IF EXISTS Cursos;
DROP TABLE IF EXISTS Tareas;
DROP TABLE IF EXISTS Informes;
DROP TABLE IF EXISTS Visitas;
DROP SEQUENCE IF EXISTS seqActividad;
DROP TABLE IF EXISTS Anotaciones;
DROP TABLE IF EXISTS DocumentosCita;
DROP TABLE IF EXISTS Citas;
DROP TABLE IF EXISTS Tutelas;
DROP TABLE IF EXISTS TutoresLegales;
DROP TABLE IF EXISTS AsignaturasProfesor;
DROP TABLE IF EXISTS Profesores;
DROP TABLE IF EXISTS Alumnos;
DROP TABLE IF EXISTS Inspectores;
DROP TABLE IF EXISTS Personas;
DROP TABLE IF EXISTS CentrosEducativos;
DROP TABLE IF EXISTS Zonas;
