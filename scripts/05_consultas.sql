USE inspeccion_educativa;

-- Consultas sobre Visita, Tarea, Informe o Actividad:

-- Visitas finalizadas que todavía no tienen informe.
--      Mostrar: número de visita, fecha, nombre del centro y nombre y
--      apellidos del inspector responsable.
--      Condiciones: estado 'Finalizada' y sin fila en Informes.


SELECT v.oid_Visita, v.Fecha, c.Nombre AS Centro, p.Nombre, p.apellidos
FROM Visitas v
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
JOIN Personas p ON p.oid_persona = v.Responsable
LEFT JOIN Informes i ON i.oid_Visita = v.oid_Visita -- LEFT para coger tmb las visitas que no tengan informe, que se rellena con NULL
WHERE v.Estado = 'Finalizada' AND i.oid_Visita IS NULL;

-- Informes graves, con el centro visitado y el inspector que hizo la visita.
--      Mostrar: fecha de la visita, nombre del centro, prioridad del
--        informe, observación y nombre completo del inspector responsable
--        (en una sola columna).
--      Condiciones: prioridad del informe 'alta' o 'urgente'.
--      Orden: primero los urgentes y, dentro de cada prioridad, de la fecha
--        más reciente a la más antigua.

SELECT v.Fecha, c.Nombre AS Centro, i.Prioridad, i.Observacion,
       p.Nombre, p.Apellidos
  FROM Visitas v
  JOIN CentrosEducativos c ON v.Centro = c.Identificacion
  JOIN Informes i ON v.oid_Visita = i.oid_Visita
  JOIN Personas p ON p.oid_Persona = v.Responsable     -- Personas, no Inspectores
 WHERE i.Prioridad = 'Alta' OR i.Prioridad = 'Urgente'
 ORDER BY i.Prioridad DESC, v.Fecha DESC;

-- Carga de trabajo de cada inspector.
--      Mostrar: nombre y apellidos del inspector, número de visitas, número
--        de tareas y total de actividades.
--      Condiciones: aparecen todos los inspectores, también con 0
--        actividades; cuentan las visitas en cualquier estado.
--      Orden: de mayor a menor total.

SELECT p.Nombre, p.Apellidos,
       COUNT(DISTINCT v.oid_Visita) AS Visitas,
       COUNT(DISTINCT t.oid_Tarea) AS Tareas,
       COUNT(DISTINCT v.oid_Visita) + COUNT(DISTINCT t.oid_Tarea) AS Carga
  FROM Inspectores i
  JOIN Personas p ON p.oid_Persona = i.oid_Persona
  LEFT JOIN Visitas v ON v.Responsable = i.oid_Persona
  LEFT JOIN Tareas t ON t.Responsable = i.oid_Persona
 GROUP BY i.oid_Persona
 ORDER BY Carga DESC;

-- Actividades de cada inspector en noviembre de 2026.
--      Mostrar: identificador del inspector y número de actividades.
--      Condiciones: visitas 'Finalizada' y tareas con fecha entre el 1 y el
--        30 de noviembre de 2026.
--      Orden: de más a menos actividades.

SELECT a.Responsable, COUNT(*) AS Actividades
FROM (SELECT Responsable, Fecha FROM Visitas WHERE Estado = 'Finalizada'
      UNION ALL
      SELECT Responsable, Fecha FROM Tareas) a -- UNION ALL junta visitas y tareas sin quitar repetidas
WHERE a.Fecha >= '2026-11-01' AND a.Fecha <= '2026-11-30'
GROUP BY a.Responsable
ORDER BY Actividades DESC;

-- Centros prioritarios que no tienen ninguna visita programada.
--      Mostrar: nombre del centro, prioridad del centro y nombre de su zona.
--      Condiciones: prioridad 'alta' o 'urgente' y sin ninguna visita
--        'Pendiente', sea cual sea su fecha.
--      Orden: primero los urgentes.

SELECT c.Nombre AS Centro, c.Prioridad, z.Nombre AS Zona
FROM CentrosEducativos c
JOIN Zonas z ON z.Codigo = c.Zona
LEFT JOIN Visitas v ON v.Centro = c.Identificacion AND v.Estado = 'Pendiente' -- el estado va en el ON para no perder centros
WHERE c.Prioridad IN ('alta', 'urgente') AND v.oid_Visita IS NULL
ORDER BY c.Prioridad DESC;

-- Centros desatendidos a 29 de noviembre de 2026.
--      Mostrar: nombre del centro, fecha de la última visita finalizada y
--        días transcurridos desde ella.
--      Condiciones: centros sin ninguna visita 'Finalizada' o cuya última
--        finalizada fue más de 30 días antes del 29-11-2026.

SELECT c.Nombre AS Centro, MAX(v.Fecha) AS UltimaVisita,
       DATEDIFF('2026-11-29', MAX(v.Fecha)) AS Dias
FROM CentrosEducativos c
LEFT JOIN Visitas v ON v.Centro = c.Identificacion AND v.Estado = 'Finalizada'
GROUP BY c.Identificacion, c.Nombre
HAVING MAX(v.Fecha) IS NULL OR DATEDIFF('2026-11-29', MAX(v.Fecha)) > 30;

-- Inspectores que han visitado todos los centros de su zona.
--      Mostrar: nombre y apellidos del inspector.
--      Condiciones: debe ser responsable de al menos una visita
--        'Finalizada' a cada centro de su zona.

SELECT p.Nombre, p.Apellidos
FROM Inspectores i
JOIN Personas p ON p.oid_Persona = i.oid_Persona
JOIN CentrosEducativos c ON c.Zona = i.Zona
LEFT JOIN Visitas v ON v.Centro = c.Identificacion AND v.Responsable = i.oid_Persona AND v.Estado = 'Finalizada'
GROUP BY i.oid_Persona, p.Nombre, p.Apellidos
HAVING COUNT(DISTINCT v.Centro) = COUNT(DISTINCT c.Identificacion); -- centros visitados = centros de la zona

-- Parejas de inspectores que han visitado un mismo centro.
--      Mostrar: nombre del centro e identificadores de los dos inspectores.
--      Condiciones: ambos son responsables de visitas 'Finalizada' a ese
--        centro; cada pareja sale una sola vez por centro.

SELECT DISTINCT c.Nombre AS Centro, a.Responsable AS Inspector1, b.Responsable AS Inspector2
FROM Visitas a
JOIN Visitas b ON a.Centro = b.Centro AND a.Responsable < b.Responsable -- el < evita parejas repetidas
JOIN CentrosEducativos c ON c.Identificacion = a.Centro
WHERE a.Estado = 'Finalizada' AND b.Estado = 'Finalizada';

-- Número de informes de cada prioridad en cada zona.
--      Mostrar: nombre de la zona, prioridad y número de informes.
--      Condiciones: solo informes con prioridad. Aparecen las combinaciones
--        de zona y prioridad que tengan algún informe.
--      Orden: por nombre de la zona y prioridad.

SELECT z.Nombre AS Zona, i.Prioridad, COUNT(*) AS Informes
FROM Zonas z
JOIN CentrosEducativos c ON c.Zona = z.Codigo
JOIN Visitas v ON v.Centro = c.Identificacion
JOIN Informes i ON i.oid_Visita = v.oid_Visita
WHERE i.Prioridad IS NOT NULL
GROUP BY z.Codigo, z.Nombre, i.Prioridad
ORDER BY z.Nombre, i.Prioridad;

-- Tiempo entre visitas consecutivas a un mismo centro.
--      Mostrar: nombre del centro, fecha de la visita y días desde la
--        visita anterior a ese centro (NULL en la primera).
--      Condiciones: solo visitas 'Finalizada'.
--      Orden: por nombre del centro y fecha.

SELECT c.Nombre AS Centro, v.Fecha, DATEDIFF(v.Fecha, MAX(a.Fecha)) AS Dias
FROM Visitas v
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
LEFT JOIN Visitas a ON a.Centro = v.Centro AND a.Estado = 'Finalizada' AND a.Fecha < v.Fecha -- a son las visitas anteriores
WHERE v.Estado = 'Finalizada'
GROUP BY v.oid_Visita, c.Nombre, v.Fecha
ORDER BY c.Nombre, v.Fecha;

-- Centros cuyos informes son, de media, graves.
--      Mostrar: nombre del centro, número de informes con prioridad y
--        prioridad media (baja = 1, media = 2, alta = 3, urgente = 4).
--      Condiciones: solo informes con prioridad; media igual o superior a 3.

SELECT c.Nombre AS Centro, COUNT(*) AS Informes,
       AVG(i.Prioridad + 0) AS Media -- el + 0 convierte el ENUM en su número
FROM Informes i
JOIN Visitas v ON v.oid_Visita = i.oid_Visita
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
WHERE i.Prioridad IS NOT NULL
GROUP BY c.Identificacion, c.Nombre
HAVING AVG(i.Prioridad + 0) >= 3;
-- Consultas sobre Desplazamientos y Dietas:

-- Liquidación de dietas de cada inspector en noviembre de 2026.
--      Mostrar: nombre y apellidos del inspector, número de desplazamientos,
--        km totales, número de almuerzos e importe total a cobrar.
--      Condiciones: desplazamientos de visitas con fecha entre el 1 y el 30
--        de noviembre de 2026. El primer desplazamiento (Origen NULL) cuenta
--        los km desde Cádiz al centro (KmDesdeCadiz).
--      Orden: de mayor a menor importe.

SELECT p.Nombre, p.Apellidos,
       COUNT(*) AS Desplazamientos,
       ROUND(SUM(IF(d.Origen IS NULL, c.KmDesdeCadiz, d.Km)), 2) AS Km, -- sin origen sale de Cádiz; ROUND quita los decimales sueltos del REAL
       SUM(COALESCE(di.Almuerzo, FALSE)) AS Almuerzos, -- TRUE cuenta como 1
       SUM(fImporteDieta(d.oid_Visita)) AS Importe -- km * tarifa + plus almuerzo del curso
FROM Desplazamientos d
JOIN Visitas v ON v.oid_Visita = d.oid_Visita
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
JOIN Personas p ON p.oid_Persona = v.Responsable
LEFT JOIN Dietas di ON di.oid_Visita = d.oid_Visita -- LEFT por si un desplazamiento no tiene dieta
WHERE v.Fecha >= '2026-11-01' AND v.Fecha <= '2026-11-30'
GROUP BY v.Responsable, p.Nombre, p.Apellidos
ORDER BY Importe DESC;

-- Ruta diaria de cada inspector.
--      Mostrar: identificador del inspector, fecha, hora de salida, origen
--        del tramo ('Cádiz' en el primero), centro de destino, km del tramo
--        y tipo de tramo ('Desde Cádiz' o 'Entre centros').
--      Condiciones: todos los desplazamientos registrados.
--      Orden: por inspector, fecha y hora de salida, para seguir la ruta.

SELECT v.Responsable AS Inspector, v.Fecha, d.HoraSalida,
       COALESCE(d.Origen, 'Cádiz') AS Origen, -- Origen NULL: sale de Cádiz
       c.Nombre AS Destino,
       IF(d.Origen IS NULL, c.KmDesdeCadiz, d.Km) AS Km,
       CASE WHEN d.Origen IS NULL THEN 'Desde Cádiz' ELSE 'Entre centros' END AS Tramo
FROM Desplazamientos d
JOIN Visitas v ON v.oid_Visita = d.oid_Visita
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
ORDER BY v.Responsable, v.Fecha, d.HoraSalida;

-- Visitas finalizadas sin desplazamiento registrado (el inspector no cobraría la dieta).
--      Mostrar: número de visita, fecha, nombre del centro y nombre y
--        apellidos del inspector responsable.
--      Condiciones: estado 'Finalizada' y sin fila en Desplazamientos.
--      Orden: por fecha.

SELECT v.oid_Visita, v.Fecha, c.Nombre AS Centro, p.Nombre, p.Apellidos
FROM Visitas v
JOIN CentrosEducativos c ON c.Identificacion = v.Centro
JOIN Personas p ON p.oid_Persona = v.Responsable
LEFT JOIN Desplazamientos d ON d.oid_Visita = v.oid_Visita -- LEFT para quedarnos con las que no tienen desplazamiento
WHERE v.Estado = 'Finalizada' AND d.oid_Visita IS NULL
ORDER BY v.Fecha;

-- Consultas sobre Persona, Inspector, Alumno, Profesor, TutorLegal y Tutela:

-- 1. Inspectores de cada zona.
--      Mostrar: nombre de la zona, nombre, apellidos y DNI del inspector y
--        si es inspector jefe.
--      Orden: por zona y, dentro de cada zona, por apellidos.

SELECT Z.Nombre AS Zona, P.Nombre, P.Apellidos, P.DNI, I.esJefe
  FROM Inspectores I
  JOIN Personas P ON P.oid_Persona = I.oid_Persona
  JOIN Zonas Z ON Z.Codigo = I.Zona
 ORDER BY Z.Nombre, P.Apellidos;

-- 2. Profesor responsable de cada centro.
--      Mostrar: nombre del centro y nombre y apellidos de su profesor
--        responsable.
--      Condiciones: aparecen todos los centros; si un centro no tiene
--        responsable, sus columnas salen a NULL.
--      Orden: por nombre del centro.

SELECT C.Nombre AS Centro, P.Nombre, P.Apellidos
  FROM CentrosEducativos C
  LEFT JOIN Profesores PR ON PR.CentroResponsable = C.Identificacion
  LEFT JOIN Personas P ON P.oid_Persona = PR.oid_Persona  -- LEFT para no perder los centros sin responsable
 ORDER BY C.Nombre;

-- 3. Tutores legales de cada alumno.
--      Mostrar: nombre y apellidos del alumno, nombre de su centro, nombre y
--        apellidos del tutor y parentesco.
--      Orden: por apellidos del alumno y después por apellidos del tutor.

SELECT P.Nombre, P.Apellidos, C.Nombre AS Centro,
       PT.Nombre AS NombreTutor, PT.Apellidos AS ApellidosTutor, T.Parentesco
  FROM Tutelas T
  JOIN Personas P ON P.oid_Persona = T.Alumno        -- datos del alumno
  JOIN Personas PT ON PT.oid_Persona = T.Tutor       -- datos del tutor (Personas aparece dos veces)
  JOIN Alumnos A ON A.oid_Persona = T.Alumno
  JOIN CentrosEducativos C ON C.Identificacion = A.Centro
 ORDER BY P.Apellidos, PT.Apellidos;

-- 4. Número de asignaturas de cada profesor.
--      Mostrar: nombre y apellidos del profesor, nombre de su centro y
--        cuántas asignaturas imparte.
--      Orden: de más asignaturas a menos.

SELECT P.Nombre, P.Apellidos, C.Nombre AS Centro, COUNT(*) AS NumAsignaturas
  FROM Personas P
  JOIN Profesores PR ON P.oid_Persona = PR.oid_PersonaCentrosEducativos
  JOIN CentrosEducativos C ON PR.Centro = C.Identificacion
  JOIN AsignaturasProfesor AP ON AP.oid_Persona = PR.oid_Persona
 GROUP BY PR.oid_Persona, P.Nombre, P.Apellidos, C.Nombre
 ORDER BY NumAsignaturas DESC;

-- 5. Número de alumnos de cada centro.
--      Mostrar: nombre del centro y número de alumnos.
--      Condiciones: aparecen todos los centros, también los que tienen 0.
--      Orden: de más a menos alumnos.

SELECT C.Nombre AS Centro, COUNT(A.oid_Persona) AS NumAlumnos
  FROM CentrosEducativos C
  LEFT JOIN Alumnos A ON A.Centro = C.Identificacion   -- COUNT de una columna no cuenta los NULL: sin alumnos da 0
 GROUP BY C.Identificacion, C.Nombre
 ORDER BY NumAlumnos DESC;

-- 6. Tutores legales con más de un alumno a su cargo.
--      Mostrar: nombre y apellidos del tutor y número de alumnos que tutela.
--      Condiciones: más de un alumno.
--      Orden: de más a menos alumnos.

SELECT P.Nombre, P.Apellidos, COUNT(*) AS NumAlumnos
  FROM Tutelas T
  JOIN Personas P ON P.oid_Persona = T.Tutor
 GROUP BY T.Tutor, P.Nombre, P.Apellidos
HAVING COUNT(*) > 1
 ORDER BY NumAlumnos DESC;

-- 7. Alumnos sin ningún tutor legal registrado.
--      Mostrar: nombre y apellidos del alumno.
--      Condiciones: el alumno no aparece en Tutelas.

SELECT P.Nombre, P.Apellidos
  FROM Alumnos A
  JOIN Personas P ON P.oid_Persona = A.oid_Persona
 WHERE A.oid_Persona NOT IN (SELECT Alumno FROM Tutelas);

-- 8. Profesores que también son tutores legales.
--      Mostrar: nombre, apellidos y DNI.
--      Condiciones: la persona está a la vez en Profesores y en TutoresLegales.
--      Orden: por apellidos.

SELECT P.Nombre, P.Apellidos, P.DNI
  FROM Profesores PR
  JOIN TutoresLegales TL ON TL.oid_Persona = PR.oid_Persona   -- la misma persona en las dos tablas
  JOIN Personas P ON P.oid_Persona = PR.oid_Persona
 ORDER BY P.Apellidos;

-- 9. Profesores de los centros de una zona.
--      Mostrar: nombre y apellidos del profesor y nombre del centro.
--      Condiciones: el centro es de la zona con código 1.
--      Orden: por centro y por apellidos.

SELECT P.Nombre, P.Apellidos, C.Nombre AS Centro
  FROM Profesores PR
  JOIN Personas P ON P.oid_Persona = PR.oid_Persona
  JOIN CentrosEducativos C ON C.Identificacion = PR.Centro
 WHERE C.Zona = 1
 ORDER BY C.Nombre, P.Apellidos;

-- 10. Inspectores que no tienen ninguna visita asignada.
--      Mostrar: nombre y apellidos del inspector y nombre de su zona.
--      Condiciones: no aparece como Responsable en ninguna visita.
--      Orden: por zona y por apellidos.

SELECT P.Nombre, P.Apellidos, Z.Nombre AS Zona
  FROM Inspectores I
  JOIN Personas P ON P.oid_Persona = I.oid_Persona
  JOIN Zonas Z ON Z.Codigo = I.Zona
  LEFT JOIN Visitas V ON V.Responsable = I.oid_Persona   -- LEFT: si no tiene visitas, V sale a NULL
 WHERE V.oid_Visita IS NULL
 ORDER BY Z.Nombre, P.Apellidos;