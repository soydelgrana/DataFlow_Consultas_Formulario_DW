-- Script de setup de tablas de configuración en DataWare
-- Ejecutar en SQL Server como administrador en la base DataWare

-- ============================================================
-- Tabla: dbo.pipeline_settings
-- Propósito: Almacenar la configuración de los pipelines de migración
--           (tabla origen, tabla destino, consulta SELECT)
-- ============================================================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'pipeline_settings' AND schema_id = SCHEMA_ID('dbo'))
BEGIN
    CREATE TABLE dbo.pipeline_settings (
        job_name VARCHAR(100) NOT NULL PRIMARY KEY,
        tabla_origen NVARCHAR(200) NOT NULL,
        tabla_destino NVARCHAR(200) NOT NULL,
        query_select NVARCHAR(MAX) NOT NULL,
        activo BIT NOT NULL DEFAULT 1,
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        updated_at DATETIME NOT NULL DEFAULT GETDATE(),
        descripcion NVARCHAR(500) NULL
    );
    
    PRINT 'Tabla dbo.pipeline_settings creada exitosamente.';
END
ELSE
BEGIN
    PRINT 'Tabla dbo.pipeline_settings ya existe.';
END
GO


-- ============================================================
-- Tabla: dbo.connection_credentials (OPCIONAL)
-- Propósito: Almacenar las credenciales de conexión a bases de datos
--           (usar con cuidado y encriptación en producción)
-- Nota: Si se usa autenticación integrada, esta tabla es opcional.
--       Puede usarse para almacenar credenciales de MySQL o bases adicionales.
-- ============================================================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'connection_credentials' AND schema_id = SCHEMA_ID('dbo'))
BEGIN
    CREATE TABLE dbo.connection_credentials (
        name VARCHAR(100) NOT NULL PRIMARY KEY,
        connection_type VARCHAR(50) NOT NULL,  -- 'mysql', 'sqlserver', etc.
        server NVARCHAR(200) NOT NULL,
        database_name NVARCHAR(100) NULL,
        [user] NVARCHAR(100) NOT NULL,
        password NVARCHAR(50) NOT NULL,  -- Considerar encriptar en producción
        port INT NULL,
        is_encrypted BIT NOT NULL DEFAULT 0,
        activo BIT NOT NULL DEFAULT 1,
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        updated_at DATETIME NOT NULL DEFAULT GETDATE(),
        descripcion NVARCHAR(500) NULL
    );
    
    PRINT 'Tabla dbo.connection_credentials creada exitosamente.';
END
ELSE
BEGIN
    PRINT 'Tabla dbo.connection_credentials ya existe.';
END
GO



-- ============================================================
-- Datos de ejemplo (comentados, descomenta para insertar)
-- ============================================================

-- Ejemplo 1: Insertar configuración para el job 

INSERT INTO dbo.pipeline_settings (job_name, tabla_origen, tabla_destino, query_select, activo, descripcion)
VALUES (
    'sitio_formulario_37',
    'sitio.solicitudes',
    '[dbo].[sitio_Formulario_37]',
    N'SELECT
    tempform_2.idsolicitud_respuestas,
    tempform_2.Datos_contacto,
    tempform_2.Correo_electronico,
    tempform_2.Nombre_emprendimiento,
    tempform_2.Nombre,
    tempform_2.Edad,
    tempform_2.Nivel_educativo,
    tempform_2.Genero,
    tempform_2.Discapacidad,
    tempform_2.Telefono_contacto,
    tempform_2.Domicilio_emprendimiento,
    tempform_2.Localidad,
    tempform_2.Barrio,
    tempform_2.Redes_sociales,
    tempform_2.Caracteristicas_emprendimiento,
    tempform_2.Desarrollo_actividad,
    tempform_2.Rama_actividad,
    tempform_2.Tipo_emprendimiento,
    tempform_2.Personas_emprendimiento,
    tempform_2.Fecha_emprendimiento,
    tempform_2.Ubicacion_emprendimiento,
    tempform_2.Aprendizaje_emprendimiento,
    tempform_2.Billetera_virtual,
    tempform_2.Nombre_billetera_virtual,
    tempform_2.Capacitaciones,
    tempform_2.Tipo_capacitaciones,
    tempform_2.Interes_capacitacion,
    tempform_2.Monotributo,
    tempform_2.Obstaculos,
    tempform_2.Ingreso_mensual,
    tempform_2.Documento,
    tempform_2.Contacto,
    tempform_2.Contacto_interes,
    tempform_2.Domicilio_personal,
    tempform_2.Descripcion_discapacidad,
    tempform_2.Telefono_emergencia,
    tempform_2.Produccion_Comercializacion,
    tempform_2.Paseo_compras,
    tempform_2.Paseo_participa,
    tempform_2.Trayectoria_formacion,
    tempform_2.Ubicacion_comercializacion,
	tempform_2.Cuestiones_fortalecer,
    tempform_2.Participa_paseo_compras,
    solicitudes.created_at AS fecha_solicitud,
    solicitudes.updated_at AS fecha_actualizacion,
    solicitudes.ip AS ip_solicitud
FROM
(SELECT
    idsolicitud_respuestas,    
    MAX(CASE WHEN idcampo_respuestas = 622 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Datos_contacto,
    MAX(CASE WHEN idcampo_respuestas = 623 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Correo_electronico,
    MAX(CASE WHEN idcampo_respuestas = 624 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Nombre_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 625 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Nombre,
    MAX(CASE WHEN idcampo_respuestas = 626 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Edad,
    MAX(CASE WHEN idcampo_respuestas = 627 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Nivel_educativo,
    MAX(CASE WHEN idcampo_respuestas = 628 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Genero,
    MAX(CASE WHEN idcampo_respuestas = 629 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Discapacidad,
    MAX(CASE WHEN idcampo_respuestas = 630 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Telefono_contacto,
    MAX(CASE WHEN idcampo_respuestas = 631 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Domicilio_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 632 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Localidad,
    MAX(CASE WHEN idcampo_respuestas = 633 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Barrio,
    MAX(CASE WHEN idcampo_respuestas = 634 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Redes_sociales,
    MAX(CASE WHEN idcampo_respuestas = 635 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Caracteristicas_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 636 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Desarrollo_actividad,
    MAX(CASE WHEN idcampo_respuestas = 637 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Rama_actividad,
    MAX(CASE WHEN idcampo_respuestas = 638 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Tipo_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 639 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Personas_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 640 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Fecha_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 641 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Ubicacion_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 642 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Aprendizaje_emprendimiento,
    MAX(CASE WHEN idcampo_respuestas = 643 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Billetera_virtual,
    MAX(CASE WHEN idcampo_respuestas = 644 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Nombre_billetera_virtual,
    MAX(CASE WHEN idcampo_respuestas = 645 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Capacitaciones,
    MAX(CASE WHEN idcampo_respuestas = 646 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Tipo_capacitaciones,
    MAX(CASE WHEN idcampo_respuestas = 647 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Interes_capacitacion,
    MAX(CASE WHEN idcampo_respuestas = 648 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Monotributo,
    MAX(CASE WHEN idcampo_respuestas = 649 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Obstaculos,
    MAX(CASE WHEN idcampo_respuestas = 650 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Ingreso_mensual,
    MAX(CASE WHEN idcampo_respuestas = 881 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Documento,
    MAX(CASE WHEN idcampo_respuestas = 882 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Contacto,
    MAX(CASE WHEN idcampo_respuestas = 883 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Contacto_interes  ,  
	MAX(CASE WHEN idcampo_respuestas = 1508 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Domicilio_personal,
    MAX(CASE WHEN idcampo_respuestas = 1509 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Descripcion_discapacidad,
    MAX(CASE WHEN idcampo_respuestas = 1510 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Telefono_emergencia,
    MAX(CASE WHEN idcampo_respuestas = 1511 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Produccion_Comercializacion,
    MAX(CASE WHEN idcampo_respuestas = 1512 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Paseo_compras,
    MAX(CASE WHEN idcampo_respuestas = 1513 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Paseo_participa,
    MAX(CASE WHEN idcampo_respuestas = 1514 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Trayectoria_formacion,
    MAX(CASE WHEN idcampo_respuestas = 1515 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Ubicacion_comercializacion,
    MAX(CASE WHEN idcampo_respuestas = 1516 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Cuestiones_fortalecer,
    MAX(CASE WHEN idcampo_respuestas = 1525 THEN CAST(valor_respuestas AS CHAR(255)) END) AS Participa_paseo_compras
FROM
    (SELECT
                               campos.id AS id_campos,
                               campos.nombre AS nombre_campos,
                               campos.id_formulario AS idform_campos,
                               respuestas.id_solicitud AS idsolicitud_respuestas,
                               respuestas.created_at AS created_respuestas,
                               respuestas.id_campo AS idcampo_respuestas,
                               respuestas.valor AS valor_respuestas,
                               respuestas.archivo AS archivo_respuestas
                               FROM campos
                               INNER JOIN respuestas ON campos.id = respuestas.id_campo
                               WHERE campos.id_formulario = 37
                ) tempform_1
GROUP BY
    idsolicitud_respuestas
) tempform_2
INNER JOIN solicitudes
                ON tempform_2.idsolicitud_respuestas = solicitudes.id
WHERE solicitudes.id_formulario = 37;'
,
    1,
    'Migración de Formulario 37 desde MySQL a DataWare'
);


-- Insertar credenciales de MySQL para `mysql_sitio`
/*
INSERT INTO dbo.connection_credentials (name, connection_type, server, database_name, [user], password, port, activo, descripcion)
VALUES (
    'mysql_sitio',
    'mysql',
    '172.18.1.40',
    'sitio',
    'Reporting',
    'Reporting',
    3306,
    1,
    'Credenciales para conectar a MySQL de sitio'
);

-- Insertar credenciales de SqlServer para `DataWare`
/*
INSERT INTO dbo.connection_credentials (name, connection_type, server, database_name, [user], password, port, activo, descripcion)
VALUES (
    'sqlserver_dataware',
    'sqlserver',
    '10.240.89.145',
    'DataWare',
    'Reporting',
    'Reporting',
    1433,
    1,
    'Credenciales para conectar a SQL Server de DataWare'
);

*/

PRINT '========================================================';
PRINT 'Script de setup completado.';
PRINT 'Próximos pasos:';
PRINT '1. Descomenta los datos de ejemplo en este script.';
PRINT '2. Ejecuta los INSERT para llenar las tablas con tu configuración.';
PRINT '3. Verifica que los datos estén correctos.';
PRINT '========================================================';
