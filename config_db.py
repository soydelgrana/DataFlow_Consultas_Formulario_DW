"""Leer configuración de pipeline desde DataWare usando bootstrap mínimo.

Requiere que exista en la base `DataWare` la tabla `dbo.pipeline_settings` con columnas:
 - job_name VARCHAR(...) PRIMARY KEY
 - tabla_origen NVARCHAR(200)
 - tabla_destino NVARCHAR(200)
 - query_select NVARCHAR(MAX)

La conexión inicial a SQL Server usa variables de entorno de bootstrap.
"""
import os

import pymssql

BOOTSTRAP_ENV_VARS = {
    "server": "DATAWARE_BOOTSTRAP_SERVER",
    "user": "DATAWARE_BOOTSTRAP_USER",
    "password": "DATAWARE_BOOTSTRAP_PASSWORD",
    "database": "DATAWARE_BOOTSTRAP_DATABASE",
}
BOOTSTRAP_PORT_ENV_VAR = "DATAWARE_BOOTSTRAP_PORT"


def get_sqlserver_bootstrap_config() -> dict:
    missing_vars = [
        env_var
        for env_var in BOOTSTRAP_ENV_VARS.values()
        if not os.getenv(env_var)
    ]
    if missing_vars:
        raise EnvironmentError(
            "Faltan variables de entorno para la conexion bootstrap a DataWare: "
            + ", ".join(missing_vars)
        )

    config = {
        key: os.environ[env_var]
        for key, env_var in BOOTSTRAP_ENV_VARS.items()
    }

    port = os.getenv(BOOTSTRAP_PORT_ENV_VAR)
    if port:
        config["port"] = int(port)

    return config


def get_sqlserver_bootstrap_connection():
    return pymssql.connect(**get_sqlserver_bootstrap_config())


def get_pipeline_settings(job_name: str = "default") -> dict:
    """Devuelve un dict con keys: TABLA_ORIGEN, TABLA_DESTINO, QUERY_SELECT

    Lanza KeyError si no existe una fila para `job_name`.
    """
    conn = get_sqlserver_bootstrap_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT tabla_origen, tabla_destino, query_select FROM dbo.pipeline_settings WHERE job_name = %s",
            (job_name,),
        )
        row = cur.fetchone()
        cur.close()
    finally:
        conn.close()

    if not row:
        raise KeyError(f"No se encontraron settings para job_name={job_name}")

    return {"TABLA_ORIGEN": row[0], "TABLA_DESTINO": row[1], "QUERY_SELECT": row[2]}


def get_mysql_credentials(name: str = "mysql_tramites") -> dict:
    """Lee credenciales MySQL desde dbo.connection_credentials en DataWare."""
    conn = get_sqlserver_bootstrap_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT server, database_name, [user], password, port FROM dbo.connection_credentials "
            "WHERE name = %s AND connection_type = 'mysql' AND activo = 1",
            (name,),
        )
        row = cur.fetchone()
        cur.close()
    finally:
        conn.close()

    if not row:
        raise KeyError(f"No se encontraron credenciales MySQL para name={name}")

    result = {
        "host": row[0],
        "database": row[1],
        "user": row[2],
        "password": row[3],
    }
    if row[4] is not None:
        result["port"] = int(row[4])
    return result


def get_sqlserver_credentials(name: str = "sqlserver_dataware") -> dict:
    """Lee credenciales SQL Server desde dbo.connection_credentials en DataWare."""
    conn = get_sqlserver_bootstrap_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT server, database_name, [user], password, port FROM dbo.connection_credentials "
            "WHERE name = %s AND connection_type = 'sqlserver' AND activo = 1",
            (name,),
        )
        row = cur.fetchone()
        cur.close()
    finally:
        conn.close()

    if not row:
        raise KeyError(f"No se encontraron credenciales SQL Server para name={name}")

    result = {
        "server": row[0],
        "user": row[2],
        "password": row[3],
        "database": row[1],
    }
    if row[4] is not None:
        result["port"] = int(row[4])
    return result
