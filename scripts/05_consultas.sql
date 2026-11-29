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

--Carga de trabajo de cada inspector.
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

