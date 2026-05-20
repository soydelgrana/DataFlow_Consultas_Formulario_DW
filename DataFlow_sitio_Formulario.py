# pip install pymssql pymysql

#Este script realiza los siguientes pasos:

 #   Conecta a MySQL y ejecuta la consulta de lectura.
 #   Conecta a SQL Server.
 #   Limpia la tabla de destino (opcional, mediante TRUNCATE) para evitar duplicados.
 #   Inserta los datos masivamente.

 #   Consulta datos desde MySQL, arma un conjunto de columnas con información de solicitudes,
 #   formularios, trámites, temas y organismos, y recarga la tabla destino en la base `DataWare`

import argparse
from datetime import datetime

import pymysql
import pymssql

from config_db import get_pipeline_settings, get_mysql_credentials, get_sqlserver_credentials

DEFAULT_JOB_NAME = "sitio_formulario_37"


def cargar_configuracion(job_name):
    # Leer settings desde DataWare (tablas dbo.pipeline_settings y dbo.connection_credentials).
    settings = get_pipeline_settings(job_name=job_name)
    mysql_connection_config = get_mysql_credentials(name="mysql_sitio")
    sqlserver_connection_config = get_sqlserver_credentials(name="sqlserver_dataware")

    return {
        "TABLA_ORIGEN": settings.get("TABLA_ORIGEN") or "",
        "TABLA_DESTINO": settings.get("TABLA_DESTINO"),
        "QUERY_SELECT": settings.get("QUERY_SELECT"),
        "MYSQL_CONNECTION_CONFIG": mysql_connection_config,
        "SQLSERVER_CONNECTION_CONFIG": sqlserver_connection_config,
    }


def migrar_datos(job_name):

    mysql_conn = None
    sqlserver_conn = None

    try:
        config = cargar_configuracion(job_name)
        tabla_destino = config["TABLA_DESTINO"]
        query_select = config["QUERY_SELECT"]
        mysql_connection_config = config["MYSQL_CONNECTION_CONFIG"]
        sqlserver_connection_config = config["SQLSERVER_CONNECTION_CONFIG"]

        log_message(f"Job seleccionado: {job_name}")

        # 1. Conexión a MySQL (Origen)
        log_message("Conectando a MySQL ...")
        mysql_conn = pymysql.connect(**mysql_connection_config)
        mysql_cursor = mysql_conn.cursor()

        # 2. Conexión a SQL Server (Destino)
        log_message("Conectando a SQL Server (DataWare)...")
        sqlserver_conn = pymssql.connect(**sqlserver_connection_config)
        sql_cursor = sqlserver_conn.cursor()

        # 3. Obtener datos de MySQL
        log_message("Ejecutando SELECT en MySQL...")
        mysql_cursor.execute(query_select)

        # Obtener nombres de columnas
        columns = [desc[0] for desc in mysql_cursor.description]

        # Consulta de Inserción (SQL Server)
        # Usamos %s como marcador de posición para pymssql
        cols = ", ".join(columns)
        placeholders = ", ".join(["%s" for _ in columns])
        QUERY_INSERT = f"INSERT INTO {tabla_destino} ({cols}) VALUES ({placeholders});"

        # Optimizacion: Usar fetchmany para no cargar todo en RAM si son millones de filas
        # Pero para un proceso standard, cargaremos por lotes.

        # Opcional: Limpiar tabla destino antes de cargar
        log_message("Limpiando tabla destino ...")
        sql_cursor.execute(f"TRUNCATE TABLE {tabla_destino};")

        # 4. Insertar en SQL Server por lotes
        batch_size = 1000
        batch = []
        total_filas = 0

        log_message("Iniciando migración de datos...")

        for fila in mysql_cursor:
            # Convertir la fila a lista para asegurar tipos si fuera necesario
            batch.append(fila)

            if len(batch) >= batch_size:
                sql_cursor.executemany(QUERY_INSERT, batch)
                total_filas += len(batch)
                log_message(f"Insertadas {total_filas} filas...")
                batch = [] # Reiniciar lote

        # Insertar el remanente final
        if batch:
            sql_cursor.executemany(QUERY_INSERT, batch)
            total_filas += len(batch)

        sqlserver_conn.commit()
        log_message(f"--- PROCESO FINALIZADO ---")
        log_message(f"Total de filas migradas exitosamente en {tabla_destino} : {total_filas}")

    except pymysql.Error as err:
        log_message(f"Error de MySQL: {err}")
        if getattr(err, "args", [None])[0] == 1045:
            log_message(
                "Revise las credenciales en dbo.connection_credentials en la base DataWare "
                "para el registro con name='mysql_sitio'."
            )
    except pymssql.Error as err:
        if sqlserver_conn is not None:
            try:
                sqlserver_conn.rollback()
            except Exception:
                pass
        log_message(f"Error de SQL Server: {err}")
    except Exception as e:
        if sqlserver_conn is not None:
            try:
                sqlserver_conn.rollback()
            except Exception:
                pass
        log_message(f"Error general: {e}")
    finally:
        # Cerrar conexiones
        if 'mysql_cursor' in locals() and mysql_cursor is not None:
            try:
                mysql_cursor.close()
            except Exception:
                pass
        if mysql_conn is not None:
            try:
                mysql_conn.close()
            except Exception:
                pass
        if 'sql_cursor' in locals() and sql_cursor is not None:
            try:
                sql_cursor.close()
            except Exception:
                pass
        if sqlserver_conn is not None:
            try:
                sqlserver_conn.close()
            except Exception:
                pass



def log_message(mensaje):
    print(f"{datetime.now().strftime('%d/%m/%Y %H:%M:%S')} - {mensaje}")


def parse_args():
    parser = argparse.ArgumentParser(
        description="Migra datos del sitio MySQL a SQL Server DataWare."
    )
    parser.add_argument(
        "job_name",
        nargs="?",
        default=DEFAULT_JOB_NAME,
        help=f"Nombre del job configurado en dbo.pipeline_settings. Default: {DEFAULT_JOB_NAME}",
    )
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()
    log_message("Iniciando migración de datos...")
    migrar_datos(args.job_name)
    log_message("Fin de la migración de datos.")
    print("")
