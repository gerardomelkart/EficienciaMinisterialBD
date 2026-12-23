-- Ejecutar una vez por ambiente, con las migraciones hasta 026 aplicadas.
-- Las entregas anteriores sin entidad corresponden al acceso nacional de Fiscalía.
SET XACT_ABORT ON;
IF COL_LENGTH('primer_respondiente.historico_lote','numero') IS NULL
    THROW 51027, 'Revise la base seleccionada y aplique las migraciones hasta 026.', 1;
BEGIN TRANSACTION;

IF COL_LENGTH('fiscalia.entrega','historica') IS NULL
    ALTER TABLE fiscalia.entrega ADD historica bit NOT NULL CONSTRAINT DF_entrega_historica DEFAULT 0;

IF COL_LENGTH('fiscalia.respuesta','tipo') IS NULL
BEGIN
    ALTER TABLE fiscalia.respuesta ADD
        tipo char(1) NULL,
        incompetencia varchar(7) NULL,
        nombre_fgr nvarchar(max) NULL, audiencia_pendiente bit NULL, control_detencion bit NULL,
        cumplimiento_masc nvarchar(40) NULL, fecha_cumplimiento date NULL, proceso_concluido bit NULL,
        motivo_no_conclusion nvarchar(max) NULL, otro_motivo nvarchar(max) NULL,
        legal_original nvarchar(max) NULL, vinculacion_original nvarchar(max) NULL, juicio_original nvarchar(max) NULL;
    ALTER TABLE fiscalia.respuesta ALTER COLUMN motivo_libertad nvarchar(max) NULL;
    ALTER TABLE fiscalia.respuesta ALTER COLUMN motivo_detencion_ilegal nvarchar(max) NULL;
    ALTER TABLE fiscalia.respuesta ALTER COLUMN motivo_no_vinculacion nvarchar(max) NULL;
    ALTER TABLE fiscalia.respuesta ALTER COLUMN situacion_conclusion nvarchar(max) NULL;
    ALTER TABLE fiscalia.respuesta_medida ALTER COLUMN medida nvarchar(max) NOT NULL;
    EXEC(N'UPDATE s SET tipo=CASE WHEN e.entidad IS NULL THEN ''F'' ELSE ''E'' END
        FROM fiscalia.respuesta s JOIN fiscalia.entrega e ON e.id=s.entrega;');
    EXEC(N'ALTER TABLE fiscalia.respuesta ALTER COLUMN tipo char(1) NOT NULL;');
    EXEC(N'ALTER TABLE fiscalia.respuesta ADD CONSTRAINT CK_respuesta_tipo
        CHECK(tipo IN (''F'',''E'') AND (incompetencia IS NULL OR
            (tipo=''F'' AND recibido_por_fiscalia=0 AND incompetencia IN (''FUERO'',''INTERNA''))));');
    DROP INDEX IF EXISTS UX_respuesta_vigente ON fiscalia.respuesta;
    EXEC(N'CREATE UNIQUE INDEX UX_respuesta_tipo_vigente ON fiscalia.respuesta(registro,tipo) WHERE vigente=1;');
END;

-- La asignación sobrevive al cambio de autoridad y al cambio de corporación de origen.
IF OBJECT_ID('fiscalia.destino','U') IS NULL
BEGIN
    CREATE TABLE fiscalia.destino(
        folio nvarchar(40) NOT NULL, id_detenido nvarchar(80) NOT NULL, id_detencion nvarchar(80) NOT NULL,
        tipo char(1) NOT NULL CHECK(tipo IN ('E','F')),
        origen varchar(15) NOT NULL CHECK(origen IN ('RND','HISTORICO','INCOMPETENCIA','ENTREGA')),
        fecha datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_destino PRIMARY KEY(folio,id_detenido,id_detencion,tipo)
    );
    EXEC(N'INSERT fiscalia.destino(folio,id_detenido,id_detencion,tipo,origen)
        SELECT DISTINCT m.folio,m.id_detenido,m.id_detencion,s.tipo,''ENTREGA''
        FROM fiscalia.respuesta s JOIN primer_respondiente.coincidencia_rnd m ON m.registro=s.registro
        WHERE m.orden=1 AND m.folio<>N'''' AND m.id_detenido<>N'''' AND m.id_detencion<>N'''';');
END;

IF OBJECT_ID('catalogo.autoridad_fiscalia','U') IS NULL
BEGIN
    CREATE TABLE catalogo.autoridad_fiscalia(
        nombre nvarchar(200) COLLATE Latin1_General_100_CI_AI PRIMARY KEY,
        tipo char(1) NOT NULL CHECK(tipo IN ('E','F'))
    );
    INSERT catalogo.autoridad_fiscalia(nombre,tipo) VALUES
        (N'','E'),(N'OTRA INSTITUCIÓN','E'),(N'FISCALÍA/PROCURADURÍA GENERAL DE JUSTICIA DEL ESTADO','E'),
        (N'FISCALÍA GENERAL DE JUSTICIA DEL ESTADO','E'),(N'PROCURADURÍA GENERAL DE JUSTICIA DEL ESTADO','E'),
        (N'FGJ','E'),(N'FGR','F'),(N'FISCALÍA GENERAL DE LA REPÚBLICA','F');
END;

EXEC(N'CREATE OR ALTER VIEW fiscalia.origen AS
    WITH casos AS (
        SELECT r.id registro, m.folio,m.id_detenido,m.id_detencion,r.entidad,a.tipo sugerido,
            ROW_NUMBER() OVER(PARTITION BY m.folio,m.id_detenido,m.id_detencion ORDER BY
                CASE WHEN v.registro IS NULL THEN 1 ELSE 0 END,r.id) posicion
        FROM primer_respondiente.registro r
        JOIN primer_respondiente.carga c ON c.id=r.id_carga
        JOIN primer_respondiente.coincidencia_rnd m ON m.registro=r.id AND m.orden=1
        LEFT JOIN catalogo.autoridad_fiscalia a ON a.nombre=TRIM(COALESCE(m.fiscalia,N'''')) COLLATE Latin1_General_100_CI_AI
        LEFT JOIN (SELECT DISTINCT registro FROM fiscalia.respuesta WHERE vigente=1) v ON v.registro=r.id
        WHERE c.estado=''CONFIRMADA'' AND c.vigente=1 AND c.reabierta=0 AND r.estado_cruce=''LOCALIZADO''
          AND m.folio<>N'''' AND m.id_detenido<>N'''' AND m.id_detencion<>N''''
    )
    SELECT registro,folio,id_detenido,id_detencion,entidad,sugerido FROM casos WHERE posicion=1;');

EXEC(N'CREATE OR ALTER PROCEDURE fiscalia.asignar_destinos AS
BEGIN
    SET NOCOUNT ON;
    INSERT fiscalia.destino(folio,id_detenido,id_detencion,tipo,origen)
    SELECT o.folio,o.id_detenido,o.id_detencion,o.sugerido,''RND'' FROM fiscalia.origen o
    WHERE o.sugerido IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM fiscalia.destino d WITH(UPDLOCK,HOLDLOCK) WHERE d.folio=o.folio
        AND d.id_detenido=o.id_detenido AND d.id_detencion=o.id_detencion AND d.tipo=o.sugerido);
END;');
EXEC fiscalia.asignar_destinos;
EXEC(N'CREATE OR ALTER VIEW fiscalia.seguimiento AS
    SELECT o.registro,o.entidad,o.folio,o.id_detenido,o.id_detencion,d.tipo,d.origen
    FROM fiscalia.origen o JOIN fiscalia.destino d ON d.folio=o.folio AND d.id_detenido=o.id_detenido
        AND d.id_detencion=o.id_detencion;');
EXEC sys.sp_refreshview N'consulta.vw_respuestas_fiscalia';
COMMIT;
