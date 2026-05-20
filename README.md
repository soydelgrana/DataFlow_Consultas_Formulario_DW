# DataFlow Consultas Formulario DW

Proceso ETL en Python para cargar en SQL Server DataWare la informacion del Formulario NN del sitio MySQL.

El script principal es `DataFlow_sitio_Formulario.py`. Lee la configuracion desde tablas en `DataWare`, ejecuta una consulta contra MySQL, limpia la tabla destino y recarga los datos en lotes.

## Alcance actual

- Job por defecto: `sitio_formulario_37`
- El `job_name` puede pasarse por parametro al ejecutar el script
- Credenciales MySQL esperadas: `mysql_sitio`
- Credenciales SQL Server esperadas: `sqlserver_dataware`
- Tabla destino esperada: `[dbo].[sitio_Formulario_37]`
- Script principal: `DataFlow_sitio_Formulario.py`
- Recarga: completa, con `TRUNCATE TABLE` antes de insertar

## Arquitectura

El proyecto usa un bootstrap minimo:

1. `config_db.py` abre una conexion inicial a SQL Server DataWare con credenciales leidas desde variables de entorno.
2. Desde `dbo.pipeline_settings` lee `tabla_origen`, `tabla_destino` y `query_select`.
3. Desde `dbo.connection_credentials` lee las credenciales activas de MySQL y SQL Server.
4. `DataFlow_sitio_Formulario.py` conecta a MySQL, ejecuta el SELECT configurado y migra las filas a SQL Server.

Flujo resumido:

```text
DataFlow_sitio_Formulario.py
  -> config_db.py
  -> DataWare bootstrap
  -> dbo.pipeline_settings
  -> dbo.connection_credentials
  -> MySQL sitio
  -> SQL Server DataWare
  -> TRUNCATE + INSERT por lotes
```

## Archivos

- `DataFlow_sitio_Formulario.py`: ETL principal del Formulario 37.
- `config_db.py`: funciones para leer configuracion y credenciales desde DataWare.
- `setup_dataware_tables.sql`: DDL y ejemplos de configuracion para `pipeline_settings` y `connection_credentials`.
- `requirements.txt`: dependencias Python.
- `Generar_EXE.cmd`: helper para generar un ejecutable con PyInstaller.

## Requisitos

- Python 3.8 o superior.
- Acceso de red a SQL Server DataWare.
- Acceso de red a MySQL `sitio`.
- Permisos en SQL Server para leer configuracion, truncar e insertar en la tabla destino.
- Variables de entorno bootstrap configuradas para leer settings y credenciales desde DataWare.
- Dependencias:

```powershell
pip install -r requirements.txt
```

`Generar_EXE.cmd` instala `pyinstaller` si no lo encuentra, pero `pyinstaller` no esta declarado en `requirements.txt`.

## Variables de entorno bootstrap

La primera conexion a SQL Server DataWare ya no usa credenciales hardcodeadas. `config_db.py` lee estos valores desde variables de entorno:

- `DATAWARE_BOOTSTRAP_SERVER`
- `DATAWARE_BOOTSTRAP_USER`
- `DATAWARE_BOOTSTRAP_PASSWORD`
- `DATAWARE_BOOTSTRAP_DATABASE`
- `DATAWARE_BOOTSTRAP_PORT` opcional

Ejemplo para la sesion actual de PowerShell:

```powershell
$env:DATAWARE_BOOTSTRAP_SERVER = "<servidor_sqlserver>"
$env:DATAWARE_BOOTSTRAP_USER = "<usuario_bootstrap>"
$env:DATAWARE_BOOTSTRAP_PASSWORD = "<password_bootstrap>"
$env:DATAWARE_BOOTSTRAP_DATABASE = "<base_configuracion>"
```

Ejemplo para dejarlo persistente en el usuario de Windows:

```powershell
[Environment]::SetEnvironmentVariable("DATAWARE_BOOTSTRAP_SERVER", "<servidor_sqlserver>", "User")
[Environment]::SetEnvironmentVariable("DATAWARE_BOOTSTRAP_USER", "<usuario_bootstrap>", "User")
[Environment]::SetEnvironmentVariable("DATAWARE_BOOTSTRAP_PASSWORD", "<password_bootstrap>", "User")
[Environment]::SetEnvironmentVariable("DATAWARE_BOOTSTRAP_DATABASE", "<base_configuracion>", "User")
```

Despues de configurar variables persistentes, abrir una nueva terminal para que PowerShell las tome.

## Parametro `job_name`

`DataFlow_sitio_Formulario.py` recibe un parametro posicional opcional `job_name`.
Ese valor se usa para leer la configuracion desde `dbo.pipeline_settings`:

```python
get_pipeline_settings(job_name=job_name)
```

Si no se informa el parametro, el script usa `sitio_formulario_37` como valor por defecto.

Ejemplos:

```powershell
python DataFlow_sitio_Formulario.py sitio_formulario_37
python DataFlow_sitio_Formulario.py
```

## Configuracion en DataWare

### `dbo.pipeline_settings`

Para el job por defecto, el script busca este registro:

```sql
SELECT tabla_origen, tabla_destino, query_select
FROM dbo.pipeline_settings
WHERE job_name = 'sitio_formulario_37';
```

Campos relevantes:

- `job_name`: nombre del job recibido por parametro. Para el caso actual: `sitio_formulario_37`.
- `tabla_origen`: referencia informativa del origen, por ejemplo `sitio.solicitudes`.
- `tabla_destino`: tabla destino usada en el `TRUNCATE` e `INSERT`, por ejemplo `[dbo].[sitio_Formulario_37]`.
- `query_select`: SELECT completo que se ejecuta en MySQL.

### `dbo.connection_credentials`

El script busca dos registros activos:

```sql
-- MySQL origen
name = 'mysql_sitio'
connection_type = 'mysql'
activo = 1

-- SQL Server destino
name = 'sqlserver_dataware'
connection_type = 'sqlserver'
activo = 1
```

Para SQL Server destino, el usuario debe tener permisos suficientes sobre la tabla destino. En particular, la migracion ejecuta `TRUNCATE TABLE`, que requiere permisos elevados sobre la tabla.

## Ejecucion

1. Preparar las tablas de configuracion en DataWare:

```powershell
sqlcmd -S 10.240.89.145 -U Reporting -P Reporting -d DataWare -i setup_dataware_tables.sql
```

2. Verificar que existan los registros de configuracion:

```sql
SELECT * FROM dbo.pipeline_settings WHERE job_name = 'sitio_formulario_37';
SELECT * FROM dbo.connection_credentials WHERE name IN ('mysql_sitio', 'sqlserver_dataware');
```

3. Instalar dependencias:

```powershell
pip install -r requirements.txt
```

4. Ejecutar la migracion:

```powershell
python DataFlow_sitio_Formulario.py sitio_formulario_37
```

Tambien se puede omitir el parametro cuando se quiere usar el job por defecto:

```powershell
python DataFlow_sitio_Formulario.py
```

## Generar EXE

Usar el helper incluido:

```powershell
.\Generar_EXE.cmd DataFlow_sitio_Formulario.py
```

El ejecutable se genera en:

```text
Ejecutables\DataFlow_sitio_Formulario.exe
```

## Comportamiento transaccional

El script hace el `TRUNCATE TABLE` y los inserts dentro de la misma conexion SQL Server. El `commit()` se ejecuta al final de la carga. Si ocurre un error de SQL Server o un error general, se intenta ejecutar `rollback()`.

Esto reduce el riesgo de dejar una carga parcial, aunque el comportamiento exacto de `TRUNCATE` dentro de transacciones depende de la base y los permisos. Se recomienda probar siempre en un ambiente controlado antes de correr contra produccion.

## Problemas conocidos e inconsistencias detectadas

Durante la revision del proyecto se detectaron estos puntos:

- El README anterior hablaba de `DataFlow Tramites DW`, pero el proyecto actual corresponde a consultas del Formulario 37 del sitio.
- El README anterior indicaba ejecutar un nombre de script inexistente. El archivo real es `DataFlow_sitio_Formulario.py`.
- El README anterior tenia caracteres rotos por encoding, por ejemplo textos de "Migracion" mal decodificados.
- `config_db.py` usa variables de entorno para la conexion bootstrap a DataWare.
- `config_db.py` tiene como default `get_mysql_credentials(name="mysql_tramites")`, aunque este pipeline llama explicitamente `mysql_sitio`.
- `setup_dataware_tables.sql` contiene un `INSERT INTO dbo.pipeline_settings` activo. Si el registro ya existe, puede fallar por clave primaria duplicada.
- `setup_dataware_tables.sql` tiene bloques de comentario de ejemplo que no estan completamente consistentes: hay un `/*` para credenciales MySQL y luego otro `/*` para SQL Server sin cerrar antes el primero.
- En `setup_dataware_tables.sql`, la tabla `connection_credentials` define `password NVARCHAR(50)`. Puede ser corto para contrasenas largas o secretos futuros.
- La consulta de ejemplo castea respuestas a `CHAR(255)`. Para campos de texto libre con acentos, signos Unicode o emojis, conviene revisar el tipo destino y considerar `NVARCHAR(MAX)` en columnas narrativas.
- `TABLA_ORIGEN` se lee en `DataFlow_sitio_Formulario.py`, pero actualmente no se usa en la logica.
- `Generar_EXE.cmd` copia `config.ini` si existe, pero el proyecto actual no usa `config.ini`.
- El repositorio no incluye un script DDL completo de creacion de `[dbo].[sitio_Formulario_37]`; solo se documenta/configura el pipeline.

## Troubleshooting

### Error: `Faltan variables de entorno para la conexion bootstrap a DataWare`

Configurar las variables `DATAWARE_BOOTSTRAP_SERVER`, `DATAWARE_BOOTSTRAP_USER`, `DATAWARE_BOOTSTRAP_PASSWORD` y `DATAWARE_BOOTSTRAP_DATABASE` en la maquina donde corre el proceso.

### Error: `String or binary data would be truncated`

La tabla destino tiene una columna mas corta que el dato recibido. Revisar la columna indicada por SQL Server y ampliar el tipo, por ejemplo a `NVARCHAR(MAX)` si es texto libre.

### Error: `No se encontraron settings para job_name=<job_name>`

Falta el registro correspondiente en `dbo.pipeline_settings`, se paso un `job_name` incorrecto o se esta consultando otra base DataWare.

### Error: `No se encontraron credenciales MySQL para name=mysql_sitio`

Falta el registro activo en `dbo.connection_credentials`.

### Error de permisos al truncar

El usuario configurado como `sqlserver_dataware` necesita permisos para ejecutar:

```sql
TRUNCATE TABLE [dbo].[sitio_Formulario_37];
```

## Seguridad

El proyecto guarda credenciales operativas en base de datos y usa variables de entorno para la conexion bootstrap. Para un uso productivo mas robusto, se recomienda:

- Mover credenciales bootstrap a un secreto administrado cuando la infraestructura lo permita.
- Encriptar o proteger la columna `password`.
- Usar usuarios con permisos minimos necesarios.
- Evitar documentar contrasenas reales en scripts versionados.

## Estado

- Version documentacion: 2.4
- Fecha revision: 2026-05-20
- Estado: documentacion actualizada y alineada con los archivos presentes en el proyecto.
