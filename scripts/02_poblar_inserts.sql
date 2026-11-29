USE inspeccion_educativa;

-- Datos de prueba, en el mismo orden que las tablas de 01_tablas.sql.
-- Zonas: equipos de inspección de zona del Plan Provincial de Actuación de Cádiz.
-- Centros: código, denominación y domicilio del listado oficial de centros de la Junta de Andalucía.
-- KmDesdeCadiz es una distancia aproximada por carretera. Las personas y sus DNI son ficticios.

INSERT INTO Zonas (Codigo, Nombre) VALUES
    (1, 'Cádiz I'),
    (2, 'Cádiz II'),
    (3, 'Jerez I'),
    (4, 'Jerez II'),
    (5, 'Sierra'),
    (6, 'Campo de Gibraltar I'),
    (7, 'Campo de Gibraltar II');

-- Prioridad calculada con RN-03 a partir de los datos de este script (baja si no hay ninguno)
INSERT INTO CentrosEducativos (Identificacion, Nombre, Zona, Ubicacion, Prioridad, KmDesdeCadiz) VALUES
    (11001762, 'IES Columela', 1, 'C/ Barcelona, 2, 11006 Cádiz', 'media', 3.0),
    (11700287, 'IES La Caleta', 1, 'C/ Sagasta, 107, 11002 Cádiz', 'alta', 1.0),
    (11602988, 'CEIP Carlos III', 1, 'Paseo Carlos III, s/n, 11003 Cádiz', 'baja', 1.0),
    (11700721, 'IES Blas Infante', 2, 'Bda. Blas Infante, s/n, 11100 San Fernando', 'media', 13.0),
    (11003205, 'IES Padre Luis Coloma', 3, 'Avda. Álvaro Domecq, 10, 11405 Jerez de la Frontera', 'urgente', 36.0),
    (11005639, 'IES Doñana', 4, 'Avda. de Huelva, s/n, 11540 Sanlúcar de Barrameda', 'baja', 63.0),
    (11000711, 'IES Alminares', 5, 'Avda. de la Constitución, s/n, 11630 Arcos de la Frontera', 'alta', 68.0),
    (11001208, 'IES Ciudad de Algeciras', 6, 'C/ Juan Ramón Jiménez, s/n, 11207 Algeciras', 'baja', 121.0),
    (11003874, 'IES Mediterráneo', 7, 'Avda. María Auxiliadora, 16, 11300 La Línea de la Concepción', 'baja', 135.0);

INSERT INTO Personas (oid_Persona, DNI, Nombre, Apellidos) VALUES
    (1, '12345678Z', 'Carmen', 'Soto Ruiz'),
    (2, '23456789D', 'Javier', 'Mena Gil'),
    (3, '34567890V', 'Luis', 'Barea Ortiz'),
    (4, '45678901G', 'Nuria', 'Campos León'),
    (5, '56789012B', 'Elena', 'Ríos Vidal'),
    (6, '67890123B', 'Jorge', 'Benítez Lara'),
    (7, '78901234X', 'Rosa', 'Navarro Gil'),
    (8, '89012345E', 'Pablo', 'Ríos Cano'),
    (9, '90123456A', 'Lucía', 'Navarro Pérez'),
    (10, '01234567L', 'Marta', 'Ríos Cano'),
    (11, '11223344B', 'Tomás', 'Prieto Sanz'),
    (12, '31458762Y', 'Antonio', 'Ruiz Carrasco'),
    (13, '28917345C', 'María José', 'Delgado Romero'),
    (14, '44120987H', 'Manuel', 'Benítez Aragón'),
    (15, '30562814T', 'Inmaculada', 'Jiménez Castro'),
    (16, '75319028P', 'Rafael', 'Ortega Medina'),
    (17, '29841376A', 'Pilar', 'Domínguez Varo'),
    (18, '48276153G', 'José Manuel', 'Rendón Sáez'),
    (19, '31907264P', 'Ana Belén', 'Gallardo Pérez'),
    (20, '52468139X', 'Cristina', 'Ramos Bermúdez'),
    (21, '27390548D', 'David', 'Corrales Gil'),
    (22, '44851276B', 'Isabel', 'Lozano Herrera'),
    (23, '30628917R', 'Miguel Ángel', 'Sánchez Vera'),
    (24, '49175386Y', 'Juan Carlos', 'Díaz Montero'),
    (25, '26593048B', 'Rocío', 'Márquez Lobato'),
    (26, '45730192M', 'Sergio', 'Galán Ríos'),
    (27, '31286475N', 'Lorena', 'Pacheco Durán'),
    (28, '77042158R', 'Daniel', 'Díaz Fuentes'),
    (29, '28659304Q', 'Alba', 'Martínez Márquez'),
    (30, '50917236C', 'Hugo', 'Galán Torres'),
    (31, '32748160R', 'Paula', 'Ramírez Pacheco'),
    (32, '46318592L', 'Laura', 'Vega Serrano');

-- Un único inspector jefe
INSERT INTO Inspectores (oid_Persona, esJefe, Zona) VALUES
    (1, TRUE, 1),
    (2, FALSE, 1),
    (3, FALSE, 2),
    (4, FALSE, 2),
    (12, FALSE, 3),
    (13, FALSE, 4),
    (14, FALSE, 5),
    (15, FALSE, 6),
    (16, FALSE, 7);

INSERT INTO Alumnos (oid_Persona, Centro) VALUES
    (8, 11001762),
    (9, 11700721),
    (10, 11001762),
    (28, 11003205),
    (29, 11005639),
    (30, 11001208),
    (31, 11000711);

-- Cada centro tiene un único responsable, que trabaja en ese centro
INSERT INTO Profesores (oid_Persona, Centro, CentroResponsable) VALUES
    (5, 11001762, 11001762),
    (6, 11700721, 11700721),
    (11, 11001762, NULL),
    (17, 11700287, 11700287),
    (18, 11602988, 11602988),
    (19, 11003205, 11003205),
    (20, 11005639, 11005639),
    (21, 11000711, 11000711),
    (22, 11001208, 11001208),
    (23, 11003874, 11003874),
    (32, 11700287, NULL);

INSERT INTO AsignaturasProfesor (oid_Persona, Asignatura) VALUES
    (5, 'Matemáticas'),
    (5, 'Física y Química'),
    (6, 'Geografía e Historia'),
    (11, 'Inglés'),
    (17, 'Lengua Castellana y Literatura'),
    (18, 'Educación Primaria'),
    (19, 'Biología y Geología'),
    (20, 'Geografía e Historia'),
    (21, 'Tecnología'),
    (22, 'Filosofía'),
    (23, 'Música'),
    (32, 'Francés'),
    (32, 'Lengua Castellana y Literatura');

INSERT INTO TutoresLegales (oid_Persona) VALUES
    (5),
    (7),
    (24),
    (25),
    (26),
    (27);

INSERT INTO Tutelas (Tutor, Alumno, Parentesco) VALUES
    (5, 8, 'Madre'),
    (5, 10, 'Madre'),
    (7, 9, 'Madre'),
    (7, 10, 'otroTutor'),
    (24, 28, 'Padre'),
    (25, 29, 'Madre'),
    (26, 30, 'Padre'),
    (27, 31, 'Madre');

INSERT INTO Citas (Num_solicitud, Fecha, Hora, Titulo, TextoSolicitud, Estado, Prioridad, Procedencia, Tutor, Alumno, Inspector) VALUES
    (101, '2026-12-03', '10:00', 'Adaptación curricular', 'Solicito una reunión para revisar la adaptación curricular de mi hijo en Matemáticas.', 'Concertada', 'alta', 'Portal_Citas', 5, 8, 2),
    (102, NULL, NULL, 'Cambio de grupo', 'Pido información sobre el procedimiento para que mi hija cambie de grupo en 2.º ESO.', 'PendienteDeRevision', NULL, 'Portal_Citas', 7, 9, NULL),
    (103, '2026-12-09', '11:30', 'Absentismo escolar', 'Quiero tratar las faltas de asistencia de mi hija y las medidas que ha tomado el centro.', 'Concertada', 'media', 'Llamada', 5, 10, 2),
    (104, NULL, NULL, 'Notas del trimestre', 'Deseo reclamar la calificación de Lengua de la primera evaluación.', 'Rechazada', NULL, 'Portal_Citas', 7, 10, NULL),
    (105, '2026-12-11', '09:30', 'Convivencia en el aula', 'Solicito una reunión por un problema de convivencia en el aula de mi hija.', 'Concertada', 'alta', 'Agenda', 7, 9, 3),
    (106, '2026-12-15', '10:00', 'Acoso escolar', 'Comunico una posible situación de acoso a mi hijo y pido la intervención de la inspección.', 'Concertada', 'urgente', 'Portal_Citas', 24, 28, 12),
    (107, NULL, NULL, 'Beca de transporte', 'Pregunto por la ayuda de transporte escolar para mi hija, que vive fuera del casco urbano.', 'PendienteDeRevision', NULL, 'Llamada', 25, 29, NULL),
    (108, '2026-12-17', '12:00', 'Orientación académica', 'Necesito orientación sobre las opciones de Bachillerato para mi hijo.', 'Concertada', 'baja', 'Agenda', 26, 30, 15);

INSERT INTO DocumentosCita (Num_solicitud, DocumentacionAdjunta) VALUES
    (101, 'informe_orientacion.pdf'),
    (101, 'dictamen_escolarizacion.pdf'),
    (102, 'solicitud_cambio_grupo.pdf'),
    (103, 'partes_asistencia.pdf'),
    (104, 'boletin_notas.pdf'),
    (104, 'reclamacion.pdf'),
    (106, 'informe_medico.pdf');

INSERT INTO Anotaciones (oid_Anotacion, Fecha, Titulo, Descripcion, Prioridad, Inspector, Centro) VALUES
    (1, '2026-11-10', 'Revisión de aulas', 'Varias aulas de la planta baja tienen humedades en las paredes.', 'media', 2, 11001762),
    (2, '2026-11-12', 'Falta de material', 'El departamento de Ciencias no dispone de material de laboratorio suficiente.', 'alta', 1, 11001762),
    (3, '2026-11-13', 'Seguimiento de absentismo', 'Aumento del absentismo en 3.º ESO comunicado por la jefatura de estudios.', 'urgente', 12, 11003205),
    (4, '2026-11-16', 'Plan de convivencia', 'El centro está actualizando su plan de convivencia; sin incidencias graves.', 'baja', 3, 11700721),
    (5, '2026-11-17', 'Obras en el gimnasio', 'El gimnasio está cerrado por obras y las clases de Educación Física se dan en el patio.', 'alta', 2, 11700287),
    (6, '2026-11-18', 'Ratio elevada en 1.º ESO', 'Los grupos de 1.º ESO superan la ratio máxima establecida.', 'alta', 14, 11000711);

-- oid_Visita lo asigna la secuencia seqActividad: en una base recién creada son 1 a 6
INSERT INTO Visitas (Fecha, HoraInicio, HoraFin, Estado, Responsable, Jefe, Centro) VALUES
    ('2026-11-09', '09:00', '11:00', 'Finalizada', 2, 1, 11001762),
    ('2026-11-09', '12:00', '13:30', 'Finalizada', 2, 1, 11700287),
    ('2026-11-10', '10:00', '12:00', 'Finalizada', 12, 1, 11003205),
    ('2026-11-16', '09:30', '11:30', 'Finalizada', 15, 1, 11001208),
    ('2026-12-10', '10:00', '12:00', 'Pendiente', 3, 1, 11700721),
    ('2026-12-14', '09:00', '10:30', 'Rechazada', 14, 1, 11000711);

INSERT INTO Informes (oid_Visita, Prioridad, Observacion) VALUES
    (1, 'media', 'Instalaciones adecuadas salvo las humedades de la planta baja.'),
    (2, 'alta', 'Las obras del gimnasio afectan al horario de Educación Física.'),
    (3, 'urgente', 'Se confirma el absentismo en 3.º ESO; se propone un plan de intervención.'),
    (4, 'baja', 'Funcionamiento correcto del centro; sin incidencias.');

-- oid_Tarea sigue la misma secuencia: 7 a 9
INSERT INTO Tareas (Fecha, HoraInicio, HoraFin, Descripcion, Responsable, Jefe) VALUES
    ('2026-11-09', '16:00', '17:30', 'Redactar los informes de las visitas del día.', 2, 1),
    ('2026-11-11', '09:00', '10:00', 'Revisar la documentación del plan de absentismo del IES Padre Luis Coloma.', 12, 1),
    ('2026-12-01', '10:00', '12:00', 'Reunión del equipo de inspección de zona Cádiz II.', 3, 1);

-- Origen, Destino y Km a NULL: primer desplazamiento del día, sale de Cádiz
INSERT INTO Desplazamientos (oid_Visita, HoraSalida, HoraLlegadaDomicilio, Origen, Destino, Km) VALUES
    (1, '08:30', NULL, NULL, NULL, NULL),
    (2, '11:30', '14:10', 'IES Columela', 'IES La Caleta', 2.5),
    (3, '09:15', '13:00', NULL, NULL, NULL),
    (4, '07:45', '15:20', NULL, NULL, NULL);

-- Almuerzo es verdadero si la llegada al domicilio es posterior a las 15:00 (RN-02)
INSERT INTO Dietas (oid_Visita, Almuerzo) VALUES
    (1, FALSE),
    (2, FALSE),
    (3, FALSE),
    (4, TRUE);

INSERT INTO Cursos (Nombre, DiasTotales, TarifaKm, PlusAlmuerzo) VALUES
    ('2025-26', 6, 0.24, 20.0),
    ('2026-27', 6, 0.24, 20.0);

INSERT INTO DiasAsuntosPersonales (oid_DAP, Inspector, Curso, DiasSolicitados) VALUES
    (1, 1, '2026-27', 2),
    (2, 2, '2026-27', 6),
    (3, 3, '2026-27', 0),
    (4, 12, '2026-27', 3),
    (5, 15, '2026-27', 1),
    (6, 1, '2025-26', 6),
    (7, 2, '2025-26', 4);
