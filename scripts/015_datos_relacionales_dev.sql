-- Borra los datos operativos de desarrollo en cada ejecución e instala el esquema relacional si falta.
-- Ejecutar después de 014, con la API detenida.
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
IF DB_NAME() <> N'EficienciaMinisterial_DEV'
    THROW 51000, 'Seleccione EficienciaMinisterial_DEV.', 1;

BEGIN TRY
BEGIN TRANSACTION;
DELETE FROM fiscalia.respuesta;
DELETE FROM fiscalia.entrega;
DELETE FROM seguridad.reapertura;
DELETE FROM seguridad.bitacora;
IF OBJECT_ID('primer_respondiente.coincidencia_rnd','U') IS NOT NULL
    EXEC(N'DELETE FROM primer_respondiente.coincidencia_rnd;');
DELETE FROM primer_respondiente.registro;
DELETE FROM primer_respondiente.carga;
UPDATE primer_respondiente.periodo SET cerrado=0 WHERE cerrado=1;

IF OBJECT_ID('primer_respondiente.coincidencia_rnd','U') IS NULL
BEGIN
    ALTER TABLE fiscalia.respuesta ADD
    recibido_por_fiscalia bit NOT NULL,
    libertad_ministerial bit NULL,
    motivo_libertad nvarchar(300) NULL,
    audiencia_inicial bit NULL,
    detencion_legal bit NULL,
    motivo_detencion_ilegal nvarchar(300) NULL,
    vinculacion_proceso bit NULL,
    motivo_no_vinculacion nvarchar(300) NULL,
    prision_preventiva bit NULL,
    masc bit NULL,
    procedimiento_abreviado bit NULL,
    inicio_juicio_oral bit NULL,
    situacion_conclusion nvarchar(300) NULL,
    comentarios nvarchar(max) NULL;

    CREATE TABLE primer_respondiente.coincidencia_rnd (
        registro bigint NOT NULL REFERENCES primer_respondiente.registro(id),
        orden int NOT NULL,
        folio nvarchar(40) NOT NULL,
        id_detenido nvarchar(80) NOT NULL,
        id_detencion nvarchar(80) NOT NULL,
        id_puesta nvarchar(80) NULL,
        nombre_pr nvarchar(max) NOT NULL,
        nombre_mp nvarchar(max) NOT NULL,
        fecha_detencion datetime2 NULL,
        entidad nvarchar(max) NOT NULL,
        fiscalia nvarchar(max) NOT NULL,
        fuero nvarchar(max) NOT NULL,
        metodo nvarchar(40) NOT NULL,
        municipio nvarchar(max) NULL,
        autoridad nvarchar(max) NULL,
        motivo nvarchar(max) NULL,
        tipo nvarchar(max) NULL,
        edad nvarchar(20) NULL,
        fecha_nacimiento datetime2 NULL,
        sexo nvarchar(max) NULL,
        nacionalidad nvarchar(max) NULL,
        delito nvarchar(max) NULL,
        CONSTRAINT PK_coincidencia_rnd PRIMARY KEY (registro, orden)
    );

    CREATE TABLE primer_respondiente.coincidencia_rnd_institucion (
        registro bigint NOT NULL,
        coincidencia int NOT NULL,
        orden int NOT NULL,
        institucion nvarchar(max) NOT NULL,
        CONSTRAINT PK_coincidencia_rnd_institucion PRIMARY KEY (registro, coincidencia, orden),
        CONSTRAINT FK_coincidencia_rnd_institucion FOREIGN KEY (registro, coincidencia)
            REFERENCES primer_respondiente.coincidencia_rnd(registro, orden) ON DELETE CASCADE
    );

    CREATE TABLE fiscalia.respuesta_medida (
        entrega bigint NOT NULL,
        registro bigint NOT NULL,
        orden int NOT NULL,
        medida nvarchar(300) NOT NULL,
        CONSTRAINT PK_respuesta_medida PRIMARY KEY (entrega, registro, orden),
        CONSTRAINT FK_respuesta_medida FOREIGN KEY (entrega, registro)
            REFERENCES fiscalia.respuesta(entrega, registro) ON DELETE CASCADE
    );
    ALTER TABLE fiscalia.respuesta DROP COLUMN datos;
    ALTER TABLE primer_respondiente.registro DROP CONSTRAINT CK_registro_rnd_json;
    ALTER TABLE primer_respondiente.registro DROP COLUMN rnd_coincidencias;
    CREATE INDEX IX_respuesta_registro ON fiscalia.respuesta(registro, entrega);
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('primer_respondiente.carga') AND name='IX_carga_consulta_periodo')
    CREATE INDEX IX_carga_consulta_periodo
        ON primer_respondiente.carga(periodo_inicio, institucion, id)
        INCLUDE (periodo_fin, folio, id_usuario)
        WHERE estado='CONFIRMADA' AND vigente=1 AND reabierta=0;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('primer_respondiente.registro') AND name='IX_registro_entidad_carga')
    CREATE INDEX IX_registro_entidad_carga
        ON primer_respondiente.registro(entidad, id_carga, fila);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('primer_respondiente.coincidencia_rnd') AND name='IX_coincidencia_rnd_identificadores')
    EXEC(N'CREATE INDEX IX_coincidencia_rnd_identificadores
        ON primer_respondiente.coincidencia_rnd(id_detencion, id_detenido)
        INCLUDE (folio, fecha_detencion);');

IF SCHEMA_ID('consulta') IS NULL EXEC('CREATE SCHEMA consulta');

EXEC(N'CREATE OR ALTER VIEW consulta.vw_detenciones AS
SELECT r.id AS registro, c.id AS carga, c.folio AS folio_entrega, c.periodo_inicio, c.periodo_fin,
    c.institucion AS corporacion, c.id_usuario, r.fila, r.entidad AS entidad_id, e.nombre AS entidad,
    r.folio_rnd, r.folio_rnd_original, r.nombre_detenido, r.fecha_detencion, r.autoridad_puesta,
    r.tipo_fuero, r.delito_detencion, r.estado_cruce, r.duplicado, r.rnd_tabla, r.rnd_fecha_fuente, r.rnd_consultado_utc
FROM primer_respondiente.registro r
JOIN primer_respondiente.carga c ON c.id=r.id_carga
JOIN catalogo.entidad e ON e.id=r.entidad
WHERE c.estado=''CONFIRMADA'' AND c.vigente=1 AND c.reabierta=0');

EXEC(N'CREATE OR ALTER VIEW consulta.vw_coincidencias_rnd AS
SELECT m.* FROM primer_respondiente.coincidencia_rnd m
JOIN consulta.vw_detenciones r ON r.registro=m.registro');

EXEC(N'CREATE OR ALTER VIEW consulta.vw_instituciones_rnd AS
SELECT i.* FROM primer_respondiente.coincidencia_rnd_institucion i
JOIN consulta.vw_detenciones r ON r.registro=i.registro');

EXEC(N'CREATE OR ALTER VIEW consulta.vw_respuestas_fiscalia AS
SELECT s.*, t.inicio, t.fin, t.entidad AS entidad_fiscalia, t.usuario, t.fecha
FROM fiscalia.respuesta s JOIN fiscalia.entrega t ON t.id=s.entrega
JOIN consulta.vw_detenciones r ON r.registro=s.registro
WHERE t.vigente=1 AND t.reabierta=0');

EXEC(N'CREATE OR ALTER VIEW consulta.vw_medidas_fiscalia AS
SELECT m.* FROM fiscalia.respuesta_medida m
JOIN consulta.vw_respuestas_fiscalia r ON r.entrega=m.entrega AND r.registro=m.registro');

IF DATABASE_PRINCIPAL_ID('lector_consulta_eficiencia') IS NULL
    CREATE ROLE lector_consulta_eficiencia;
GRANT SELECT ON SCHEMA::consulta TO lector_consulta_eficiencia;

COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT
    (SELECT COUNT_BIG(*) FROM primer_respondiente.carga) AS cargas,
    (SELECT COUNT_BIG(*) FROM primer_respondiente.registro) AS registros,
    (SELECT COUNT_BIG(*) FROM fiscalia.entrega) AS entregas_fiscalia,
    (SELECT COUNT_BIG(*) FROM fiscalia.respuesta) AS respuestas_fiscalia,
    (SELECT COUNT_BIG(*) FROM primer_respondiente.coincidencia_rnd) AS coincidencias_rnd,
    (SELECT COUNT_BIG(*) FROM seguridad.reapertura) AS reaperturas,
    (SELECT COUNT_BIG(*) FROM seguridad.bitacora) AS bitacora,
    (SELECT COUNT_BIG(*) FROM seguridad.usuario) AS usuarios,
    (SELECT COUNT_BIG(*) FROM seguridad.usuario_acceso) AS accesos;
