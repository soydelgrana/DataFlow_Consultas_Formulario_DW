"""Leer configuración de pipeline desde DataWare usando bootstrap mínimo.

Requiere que exista en la base `DataWare` la tabla `dbo.pipeline_settings` con columnas:
 - job_name VARCHAR(...) PRIMARY KEY
 - tabla_origen NVARCHAR(200)
 - tabla_destino NVARCHAR(200)
 - query_select NVARCHAR(MAX)

La conexión inicial a SQL Server usa credenciales hardcodeadas de bootstrap.
"""
import pymssql

SQLSERVER_DB_CONFIG = {
    "server": "10.240.89.145",
    "user": "Reporting",
    "password": "Reporting",
    "database": "DataWare",
}


def get_sqlserver_bootstrap_connection():
    return pymssql.connect(**SQLSERVER_DB_CONFIG)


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
