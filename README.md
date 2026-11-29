# Sistema de Gestión de la Inspección Educativa

**Servicio Provincial de Inspección Educativa de Cádiz**

Proyecto de **Bases de Datos** · 2º Ingeniería Informática – Inteligencia Artificial
ETSII · Universidad de Sevilla · Curso 2026/2027

Base de datos en MariaDB para gestionar centros educativos y zonas, personas, citas, anotaciones, actividades de los inspectores (visitas y tareas), informes, desplazamientos, dietas y días de asuntos personales.

## Requisitos

- **MariaDB 10.3 o superior** (se usan secuencias). Scripts probados en MariaDB 10.11.
- Un cliente SQL: **HeidiSQL** o el cliente de terminal `mariadb`.
- Un usuario con permisos para crear bases de datos, tablas, secuencias, procedimientos y disparadores (por ejemplo, `root`).

## Orden de ejecución

| Paso | Script | Contenido |
| :-: | --- | --- |
| 1 | `scripts/00_crear_bd.sql` | Crea la base de datos `inspeccion_educativa` y borra los objetos anteriores |
| 2 | `scripts/01_tablas.sql` | Tablas, secuencia y restricciones |
| 3 | `scripts/03_funciones_procedimientos.sql` | Funciones y procedimientos |
| 4 | `scripts/04_triggers.sql` | Disparadores de las reglas de negocio |
| 5 | `scripts/02_inserts.sql` | Datos de prueba |
| 6 | `scripts/05_consultas.sql` | Consultas |

> **Los datos (`02`) se cargan después de los disparadores (`04`)**, para que se comprueben las reglas de negocio y se calculen los valores automáticos, como el plus de almuerzo.

> Para volver a empezar, ejecuta de nuevo todos los pasos desde el 1. **Se perderán los datos existentes.**

## Opción A: HeidiSQL

1. Clona el repositorio o descárgalo como ZIP:
   ```bash
   git clone https://github.com/lorenzomaranon/ProyectoBD_Inspeccion_Educativa.git
   ```
2. Abre HeidiSQL y conéctate a tu servidor MariaDB.
3. Abre el primer script con **Archivo → Cargar archivo SQL**. Si pregunta por la codificación, elige **UTF-8**.
4. Pulsa **F9** para ejecutarlo entero.
5. Repite los pasos 3 y 4 con los demás scripts, en el orden de la tabla.
6. Pulsa **F5** para actualizar el árbol de objetos.

## Opción B: terminal

Desde la carpeta del repositorio, entra en `scripts` y abre el cliente:

```bash
cd scripts
mariadb -u root -p --default-character-set=utf8mb4
```

Dentro del cliente, ejecuta:

```sql
source 00_crear_bd.sql
source 01_tablas.sql
source 03_funciones_procedimientos.sql
source 04_triggers.sql
source 02_inserts.sql
source 05_consultas.sql
```

## Comprobar la instalación

```sql
USE inspeccion_educativa;
SHOW FULL TABLES;
SHOW TRIGGERS;
SHOW PROCEDURE STATUS WHERE Db = 'inspeccion_educativa';
```

Deben aparecer **19 tablas** y la secuencia `seqActividad`, además de los disparadores y procedimientos.

## Problemas frecuentes

| Problema | Solución |
| --- | --- |
| `Access denied` | Revisa el usuario, la contraseña y sus permisos |
| `Table ... doesn't exist` | Se ha saltado un script o ha fallado uno anterior. Empieza desde el paso 1 |
| `... already exists` | Ejecuta primero `00_crear_bd.sql` |
| Error de sintaxis cerca de `DELIMITER` | Usa HeidiSQL o el cliente `mariadb`; `DELIMITER` es un comando del cliente |
| Tildes o eñes mal escritas | Usa la codificación `utf8mb4` / UTF-8 |

## Estructura del repositorio

```text
ProyectoBD_Inspeccion_Educativa/
├── .github/workflows/   # Validación de los diagramas PlantUML
├── docs/                # Enlace a la memoria del proyecto
├── modelado/            # Modelos conceptual y relacional (.puml)
├── scripts/             # Scripts SQL
└── README.md
```

## Equipo

| Integrante | GitHub |
| --- | --- |
| Lorenzo Marañón Piñero | [@lorenzomaranon](https://github.com/lorenzomaranon) |
| Roberto Martín Carmona | [@Robertomartin-7](https://github.com/Robertomartin-7) |
| Jaime Martín Palomino | [@Jaiime07](https://github.com/Jaiime07) |
| Javier Portillo Velasco | [@javiporti](https://github.com/javiporti) |
