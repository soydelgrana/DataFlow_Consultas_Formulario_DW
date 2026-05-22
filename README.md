# DataFlow Consultas Formulario DW

Proceso ETL en Python para cargar respuestas del Formulario 37 del sitio MySQL en SQL Server DataWare.

El punto de entrada es `DataFlow_sitio_Formulario.py`. El script lee la configuracion del pipeline desde DataWare, ejecuta un `SELECT` contra MySQL, limpia la tabla destino y recarga los datos en lotes.

## Alcance

- Job por defecto: `37`
- Parametro opcional: `job_name`
- Origen esperado: MySQL, credencial `mysql_sitio`
- Destino esperado: SQL Server DataWare, credencial `sqlserver_dataware`
- Tabla destino configurada: `[dbo].[sitio_Formulario_37]`
- Tipo de carga: completa, con `TRUNCATE TABLE` antes de insertar
- Batch de insercion: 1000 filas

## Archivos principales

- `DataFlow_sitio_Formulario.py`: ejecuta la migracion.
- `config_db.py`: lee configuracion y credenciales desde DataWare.
- `setup_dataware_tables.sql`: crea las tablas de configuracion y contiene un ejemplo para el job `37`.
- `requirements.txt`: dependencias Python.
- `Generar_EXE.cmd`: genera un ejecutable con PyInstaller en `Ejecutables\`.

## Flujo

```text
DataFlow_sitio_Formulario.py
  -> config_db.py
  -> variables de entorno bootstrap
  -> SQL Server DataWare
  -> dbo.pipeline_settings
  -> dbo.connection_credentials
  -> MySQL sitio
  -> TRUNCATE + INSERT en SQL Server DataWare
```

## Requisitos

- Python 3.8 o superior.
- Acceso de red a SQL Server DataWare.
- Acceso de red a MySQL sitio.
- Permisos para leer `dbo.pipeline_settings` y `dbo.connection_credentials`.
- Permisos para ejecutar `TRUNCATE TABLE` e insertar en la tabla destino.
- Dependencias instaladas:

```powershell
pip install -r requirements.txt
```

`Generar_EXE.cmd` instala `pyinstaller` si no lo encuentra. PyInstaller no esta incluido en `requirements.txt` porque solo se necesita para empaquetar.

## Variables de entorno bootstrap

La primera conexion a DataWare se toma desde variables de entorno. Estas credenciales solo se usan para leer la configuracion y las credenciales operativas guardadas en DataWare.

Variables requeridas:

- `DATAWARE_BOOTSTRAP_SERVER`
- `DATAWARE_BOOTSTRAP_USER`
- `DATAWARE_BOOTSTRAP_PASSWORD`
- `DATAWARE_BOOTSTRAP_DATABASE`

Variable opcional:

- `DATAWARE_BOOTSTRAP_PORT`

Ejemplo de configuracion para la sesion actual de PowerShell:

```powershell
$env:DATAWARE_BOOTSTRAP_SERVER = "<servidor>"
$env:DATAWARE_BOOTSTRAP_USER = "<usuario>"
$env:DATAWARE_BOOTSTRAP_PASSWORD = "<password>"
$env:DATAWARE_BOOTSTRAP_DATABASE = "DataWare"
$env:DATAWARE_BOOTSTRAP_PORT = "1433"
```

Si las variables se configuran de forma persistente en Windows, abrir una nueva terminal antes de ejecutar el proceso.

## Configuracion en DataWare

### `dbo.pipeline_settings`

El script busca la configuracion por `job_name`:

```sql
SELECT tabla_origen, tabla_destino, query_select
FROM dbo.pipeline_settings
WHERE job_name = '37';
```

Campos usados:

- `job_name`: identificador del pipeline. Por defecto, `37`.
- `tabla_origen`: referencia informativa del origen.
- `tabla_destino`: tabla usada en `TRUNCATE TABLE` e `INSERT`.
- `query_select`: consulta completa que se ejecuta en MySQL.

### `dbo.connection_credentials`

El proceso espera dos registros activos:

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

Para SQL Server destino, el usuario debe tener permisos suficientes sobre la tabla configurada en `tabla_destino`.

## Preparacion inicial

1. Ejecutar el script de setup en la base DataWare:

```powershell
sqlcmd -S <servidor> -U <usuario> -P <password> -d DataWare -i setup_dataware_tables.sql
```

2. Verificar la configuracion:

```sql
SELECT * FROM dbo.pipeline_settings WHERE job_name = '37';
SELECT * FROM dbo.connection_credentials WHERE name IN ('mysql_sitio', 'sqlserver_dataware');
```

3. Instalar dependencias:

```powershell
pip install -r requirements.txt
```

## Ejecucion

Ejecutar con el job por defecto:

```powershell
python DataFlow_sitio_Formulario.py
```

Ejecutar indicando el job:

```powershell
python DataFlow_sitio_Formulario.py 37
```

El proceso imprime logs con fecha y hora para la conexion, ejecucion del `SELECT`, limpieza de destino e insercion por lotes.

## Generar EXE

Usar el helper incluido:

```powershell
.\Generar_EXE.cmd DataFlow_sitio_Formulario.py
```

El ejecutable se genera en:

```text
Ejecutables\DataFlow_sitio_Formulario.exe
```

Para ejecutar el EXE, la maquina tambien debe tener configuradas las variables de entorno bootstrap y conectividad hacia MySQL y SQL Server.

## Comportamiento transaccional

El script abre una conexion a SQL Server, ejecuta `TRUNCATE TABLE`, inserta los datos por lotes y hace `commit()` al final.

Si ocurre un error de SQL Server o un error general, intenta ejecutar `rollback()`. Se recomienda probar los permisos y el comportamiento del `TRUNCATE` en un ambiente controlado antes de correr contra produccion.

## Consideraciones del script SQL

- `setup_dataware_tables.sql` contiene un `INSERT` activo para `dbo.pipeline_settings` con `job_name = '37'`. Si el registro ya existe, SQL Server puede devolver error por clave primaria duplicada.
- Los `INSERT` de credenciales estan pensados como ejemplo. Revisar los bloques de comentario del script antes de descomentarlos y proteger los valores antes de usarlos en ambientes productivos.
- La columna `password` de `dbo.connection_credentials` esta definida como `NVARCHAR(50)`. Si se usan secretos mas largos, ampliar el tipo.
- La consulta de ejemplo castea respuestas a `CHAR(255)`. Si hay textos libres extensos o caracteres especiales, revisar la definicion de la tabla destino.
- El repositorio no incluye el DDL completo de `[dbo].[sitio_Formulario_37]`; esa tabla debe existir antes de ejecutar la carga.

## Troubleshooting

### Faltan variables de entorno bootstrap

Configurar:

```text
DATAWARE_BOOTSTRAP_SERVER
DATAWARE_BOOTSTRAP_USER
DATAWARE_BOOTSTRAP_PASSWORD
DATAWARE_BOOTSTRAP_DATABASE
```

### No se encontraron settings para el job

Verificar que exista una fila en `dbo.pipeline_settings` para el `job_name` usado al ejecutar el script.

### No se encontraron credenciales MySQL o SQL Server

Verificar que existan registros activos en `dbo.connection_credentials` con los nombres esperados:

```text
mysql_sitio
sqlserver_dataware
```

### Error de permisos al truncar

El usuario configurado como `sqlserver_dataware` debe poder ejecutar:

```sql
TRUNCATE TABLE [dbo].[sitio_Formulario_37];
```

### String or binary data would be truncated

La tabla destino tiene una columna mas corta que el dato recibido desde MySQL. Revisar la columna reportada por SQL Server y ampliar el tipo si corresponde.

## Seguridad

- Evitar versionar contrasenas reales.
- Usar usuarios con permisos minimos necesarios.
- Proteger las credenciales guardadas en `dbo.connection_credentials`.
- Preferir un gestor de secretos cuando la infraestructura lo permita.
- Revisar logs y permisos antes de ejecutar el proceso en produccion.

## Estado

- Documentacion actualizada: 2026-05-22
- Script principal revisado: `DataFlow_sitio_Formulario.py`
- Estado: README alineado con los archivos presentes en el proyecto.
