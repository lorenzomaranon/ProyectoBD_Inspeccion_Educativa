# Sistema de Gestión de la Inspección Educativa

**Servicio Provincial de Inspección Educativa de Cádiz**

Proyecto de **Bases de Datos** · 2º Ingeniería Informática – Inteligencia Artificial
ETSII · Universidad de Sevilla · Curso 2026/2027

Base de datos en MariaDB para gestionar centros educativos y zonas, personas, citas, anotaciones, actividades de los inspectores (visitas y tareas), informes, desplazamientos, dietas y días de asuntos personales.

## Requisitos

- **MariaDB 10.3 o superior** (se usan secuencias). Scripts probados en MariaDB 13.0.2.
- Un cliente SQL: **HeidiSQL** o el cliente de terminal `mariadb`.
- Un usuario con permisos para crear bases de datos, tablas, secuencias, procedimientos y disparadores (por ejemplo, `root`).

## Obtener los ficheros

**Si has recibido el ZIP de la entrega**, descomprímelo. No hace falta git. Dentro encontrarás este fichero (`README.md`) y la carpeta `scripts/` con los scripts. Todas las rutas de este documento son relativas a la carpeta donde lo hayas descomprimido.

**Si trabajas con el repositorio**, clónalo:

```bash
git clone https://github.com/lorenzomaranon/ProyectoBD_Inspeccion_Educativa.git
cd ProyectoBD_Inspeccion_Educativa
```

## Orden de ejecución

| Paso | Script | Contenido |
| :-: | --- | --- |
| 1 | `scripts/00_crear_bd.sql` | Crea la base de datos `inspeccion_educativa` y borra los objetos anteriores |
| 2 | `scripts/01_tablas.sql` | Tablas, secuencia y restricciones |
| 3 | `scripts/02_poblar_inserts.sql` | Datos de prueba |
| 4 | `scripts/03_funciones_procedimientos.sql` | Funciones y procedimientos |
| 5 | `scripts/04_triggers.sql` | Disparadores de las reglas de negocio |
| 6 | `scripts/05_consultas.sql` | Consultas |
| 7 | `scripts/06_pruebas_reglas.sql` | Pruebas de las restricciones: cada regla con un caso que debe rechazarse y otro que debe aceptarse |

> **Los datos (`02`) se cargan antes que las funciones y procedimientos (`03`) y los disparadores (`04`)**, así que los disparadores no validan los datos iniciales: solo comprueban lo que se inserte o modifique después. Los datos de `02` ya cumplen las reglas de negocio.

> `06_pruebas_reglas.sql` no modifica los datos: crea sus propios datos de prueba dentro de una transacción, deshace todo con `ROLLBACK` al terminar y muestra una tabla con el resultado de cada prueba (todas deben salir `OK`).

> Para volver a empezar, ejecuta de nuevo todos los pasos desde el 1. **Se perderán los datos existentes.**

## Opción A: HeidiSQL

1. Abre HeidiSQL y conéctate a tu servidor MariaDB.
2. Abre el primer script con **Archivo → Cargar archivo SQL**. Si pregunta por la codificación, elige **UTF-8**.
3. Pulsa **F9** para ejecutarlo entero.
4. Repite los pasos 2 y 3 con los demás scripts, en el orden de la tabla.
5. Pulsa **F5** para actualizar el árbol de objetos.

## Opción B: terminal

Desde la carpeta del proyecto, entra en `scripts` y abre el cliente:

```bash
cd scripts
mariadb -u root -p --default-character-set=utf8mb4
```

Dentro del cliente, ejecuta:

```sql
source 00_crear_bd.sql
source 01_tablas.sql
source 02_poblar_inserts.sql
source 03_funciones_procedimientos.sql
source 04_triggers.sql
source 05_consultas.sql
source 06_pruebas_reglas.sql
```

## Comprobar la instalación

```sql
USE inspeccion_educativa;
SHOW FULL TABLES;
SHOW TRIGGERS;
SHOW PROCEDURE STATUS WHERE Db = 'inspeccion_educativa';
SHOW FUNCTION STATUS WHERE Db = 'inspeccion_educativa';
```

Deben aparecer **19 tablas**, la secuencia `seqActividad`, **43 disparadores**, **8 procedimientos** y **2 funciones**.

## Escenarios de prueba

La carpeta `escenarios/` contiene dos escenarios de prueba del modelo conceptual. Cada uno tiene su descripción (`Situacion.md`), su diagrama de objetos, las clases del modelo conceptual que intervienen y un script que comprueba paso a paso lo que ocurre en la base de datos.

| Escenario | Carpeta | Script |
| --- | --- | --- |
| 1. Una jornada con dos centros y regreso a casa a las 16:00 | `escenarios/escenario_1/` | `escenario_1_pruebas.sql` |
| 2. Una familia pide cita y el caso acaba en una visita | `escenarios/escenario_2/` | `escenario_2_pruebas.sql` |

Cada escenario crea sus propios datos, así que **no se carga `02_poblar_inserts.sql`**. Sobre una base de datos recién creada, ejecuta `00`, `01`, `03`, `04` y después el script del escenario. Por ejemplo, desde la carpeta del proyecto:

```bash
cd scripts
mariadb -u root -p --default-character-set=utf8mb4
```

```sql
source 00_crear_bd.sql
source 01_tablas.sql
source 03_funciones_procedimientos.sql
source 04_triggers.sql
source ../escenarios/escenario_1/escenario_1_pruebas.sql
```

Para el otro escenario, repite los cuatro primeros `source` y cambia la última ruta. El script termina con una tabla que indica, para cada paso, el resultado esperado, el obtenido y si es OK o FALLA. El escenario 2 fija la fecha actual en el 30-11-2026, para que sus resultados no dependan del día en que se ejecute.

## Problemas frecuentes

| Problema | Solución |
| --- | --- |
| `Access denied` | Revisa el usuario, la contraseña y sus permisos |
| `Table ... doesn't exist` | Se ha saltado un script o ha fallado uno anterior. Empieza desde el paso 1 |
| `... already exists` | Ejecuta primero `00_crear_bd.sql` |
| `Duplicate entry` al ejecutar un escenario | Se ha cargado `02_poblar_inserts.sql`. Ejecuta `00`, `01`, `03`, `04` y el escenario, sin `02` |
| Error de sintaxis cerca de `DELIMITER` | Usa HeidiSQL o el cliente `mariadb`; `DELIMITER` es un comando del cliente |
| Tildes o eñes mal escritas | Usa la codificación `utf8mb4` / UTF-8 |

## Estructura del repositorio

```text
ProyectoBD_Inspeccion_Educativa/
├── .github/workflows/   # Validación de los diagramas PlantUML
├── docs/                # Memoria del proyecto
├── escenarios/          # Escenarios de prueba
│   ├── escenario_1/     # Situacion.md, diagramas (.puml y .png) y script de pruebas
│   └── escenario_2/
├── modelado/            # Modelos conceptual y relacional (.puml)
├── scripts/             # Scripts SQL (00 a 06)
└── README.md
```

## Equipo

| Integrante | GitHub |
| --- | --- |
| Lorenzo Marañón Piñero | [@lorenzomaranon](https://github.com/lorenzomaranon) |
| Roberto Martín Carmona | [@Robertomartin-7](https://github.com/Robertomartin-7) |
| Jaime Martín Palomino | [@Jaiime07](https://github.com/Jaiime07) |
| Javier Portillo Velasco | [@javiporti](https://github.com/javiporti) |
