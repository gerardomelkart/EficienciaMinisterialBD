-- Convierte las entregas existentes. Ejecutar después de 014, con la API detenida.
SET XACT_ABORT ON;
IF DB_NAME() <> N'EficienciaMinisterial_DEV'
    THROW 51000, 'Seleccione EficienciaMinisterial_DEV.', 1;

BEGIN TRY
BEGIN TRANSACTION;
IF OBJECT_ID('primer_respondiente.coincidencia_rnd','U') IS NULL
BEGIN
    ALTER TABLE fiscalia.respuesta ADD
    recibido_por_fiscalia bit NULL,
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
    EXEC(N'
    IF EXISTS (SELECT 1 FROM fiscalia.respuesta WHERE ISJSON(datos) <> 1)
        THROW 51001, ''Hay una respuesta de Fiscalia con formato invalido.'', 1;

    SELECT s.entrega, s.registro, j.* INTO #respuestas
    FROM fiscalia.respuesta s
    CROSS APPLY OPENJSON(s.datos) WITH (
        recibido_por_fiscalia nvarchar(max) ''$."RECIBIDO POR FISCALÍA"'',
        libertad_ministerial nvarchar(max) ''$."LIBERTAD MINISTERIAL"'',
        motivo_libertad nvarchar(max) ''$."MOTIVO LIBERTAD"'',
        audiencia_inicial nvarchar(max) ''$."AUDIENCIA INICIAL"'',
        detencion_legal nvarchar(max) ''$."DETENCIÓN LEGAL"'',
        motivo_detencion_ilegal nvarchar(max) ''$."MOTIVO DETENCIÓN ILEGAL"'',
        vinculacion_proceso nvarchar(max) ''$."VINCULACIÓN A PROCESO"'',
        motivo_no_vinculacion nvarchar(max) ''$."MOTIVO NO VINCULACIÓN"'',
        prision_preventiva nvarchar(max) ''$."PRISIÓN PREVENTIVA"'',
        masc nvarchar(max) ''$."MASC"'',
        procedimiento_abreviado nvarchar(max) ''$."PROCEDIMIENTO ABREVIADO"'',
        inicio_juicio_oral nvarchar(max) ''$."INICIO DE JUICIO ORAL"'',
        situacion_conclusion nvarchar(max) ''$."SITUACIÓN O CONCLUSIÓN DEL PROCESO"'',
        comentarios nvarchar(max) ''$."COMENTARIOS"'',
        medida_cautelar nvarchar(max) ''$."MEDIDA CAUTELAR"''
    ) j;

    IF (SELECT COUNT_BIG(*) FROM #respuestas) <> (SELECT COUNT_BIG(*) FROM fiscalia.respuesta)
        THROW 51002, ''No se pudieron convertir todas las respuestas de Fiscalia.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE recibido_por_fiscalia IS NOT NULL AND recibido_por_fiscalia NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en recibido_por_fiscalia.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE libertad_ministerial IS NOT NULL AND libertad_ministerial NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en libertad_ministerial.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE audiencia_inicial IS NOT NULL AND audiencia_inicial NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en audiencia_inicial.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE detencion_legal IS NOT NULL AND detencion_legal NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en detencion_legal.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE vinculacion_proceso IS NOT NULL AND vinculacion_proceso NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en vinculacion_proceso.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE prision_preventiva IS NOT NULL AND prision_preventiva NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en prision_preventiva.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE masc IS NOT NULL AND masc NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en masc.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE procedimiento_abreviado IS NOT NULL AND procedimiento_abreviado NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en procedimiento_abreviado.'', 1;
    IF EXISTS (SELECT 1 FROM #respuestas WHERE inicio_juicio_oral IS NOT NULL AND inicio_juicio_oral NOT IN (N''Sí'', N''Si'', N''No''))
        THROW 51003, ''Valor inesperado en inicio_juicio_oral.'', 1;

    IF EXISTS (SELECT 1 FROM #respuestas WHERE recibido_por_fiscalia IS NULL)
        THROW 51004, ''Hay respuestas sin indicador de recepcion.'', 1;

    UPDATE s SET
        s.recibido_por_fiscalia=CASE j.recibido_por_fiscalia WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.libertad_ministerial=CASE j.libertad_ministerial WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.motivo_libertad=j.motivo_libertad,
        s.audiencia_inicial=CASE j.audiencia_inicial WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.detencion_legal=CASE j.detencion_legal WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.motivo_detencion_ilegal=j.motivo_detencion_ilegal,
        s.vinculacion_proceso=CASE j.vinculacion_proceso WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.motivo_no_vinculacion=j.motivo_no_vinculacion,
        s.prision_preventiva=CASE j.prision_preventiva WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.masc=CASE j.masc WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.procedimiento_abreviado=CASE j.procedimiento_abreviado WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.inicio_juicio_oral=CASE j.inicio_juicio_oral WHEN N''Sí'' THEN 1 WHEN N''Si'' THEN 1 WHEN N''No'' THEN 0 END,
        s.situacion_conclusion=j.situacion_conclusion,
        s.comentarios=j.comentarios
    FROM fiscalia.respuesta s
    JOIN #respuestas j ON j.entrega=s.entrega AND j.registro=s.registro;

    INSERT fiscalia.respuesta_medida (entrega, registro, orden, medida)
    SELECT j.entrega, j.registro, CONVERT(int, m.[key])+1, TRIM(m.value)
    FROM #respuestas j
    CROSS APPLY OPENJSON(N''["'' + REPLACE(STRING_ESCAPE(j.medida_cautelar, ''json''), '';'', N''","'') + N''"]'') m
    WHERE TRIM(m.value) <> N'''';

    ALTER TABLE fiscalia.respuesta ALTER COLUMN recibido_por_fiscalia bit NOT NULL;
    ALTER TABLE fiscalia.respuesta DROP COLUMN datos;
');
    EXEC(N'
    INSERT primer_respondiente.coincidencia_rnd (registro, orden, folio, id_detenido, id_detencion, id_puesta, nombre_pr, nombre_mp, fecha_detencion, entidad, fiscalia, fuero, metodo, municipio, autoridad, motivo, tipo, edad, fecha_nacimiento, sexo, nacionalidad, delito)
    SELECT r.id, CONVERT(int, a.[key])+1, j.Folio, j.IdDetenido, j.IdDetencion, j.IdPuesta, j.NombrePr, j.NombreMp, j.FechaDetencion, j.Entidad, j.Fiscalia, j.Fuero, j.Metodo, j.Municipio, j.Autoridad, j.Motivo, j.Tipo, j.Edad, j.FechaNacimiento, j.Sexo, j.Nacionalidad, j.Delito
    FROM primer_respondiente.registro r
    CROSS APPLY OPENJSON(r.rnd_coincidencias) a
    CROSS APPLY OPENJSON(a.value) WITH (
        Folio nvarchar(max) ''$.Folio'',
        IdDetenido nvarchar(max) ''$.IdDetenido'',
        IdDetencion nvarchar(max) ''$.IdDetencion'',
        IdPuesta nvarchar(max) ''$.IdPuesta'',
        NombrePr nvarchar(max) ''$.NombrePr'',
        NombreMp nvarchar(max) ''$.NombreMp'',
        FechaDetencion datetime2 ''$.FechaDetencion'',
        Entidad nvarchar(max) ''$.Entidad'',
        Fiscalia nvarchar(max) ''$.Fiscalia'',
        Fuero nvarchar(max) ''$.Fuero'',
        Metodo nvarchar(max) ''$.Metodo'',
        Municipio nvarchar(max) ''$.Municipio'',
        Autoridad nvarchar(max) ''$.Autoridad'',
        Motivo nvarchar(max) ''$.Motivo'',
        Tipo nvarchar(max) ''$.Tipo'',
        Edad nvarchar(max) ''$.Edad'',
        FechaNacimiento datetime2 ''$.FechaNacimiento'',
        Sexo nvarchar(max) ''$.Sexo'',
        Nacionalidad nvarchar(max) ''$.Nacionalidad'',
        Delito nvarchar(max) ''$.Delito''
    ) j;

    IF (SELECT COUNT_BIG(*) FROM primer_respondiente.coincidencia_rnd) <>
       (SELECT COUNT_BIG(*) FROM primer_respondiente.registro r CROSS APPLY OPENJSON(r.rnd_coincidencias))
        THROW 51005, ''No se pudieron convertir todas las coincidencias RND.'', 1;

    INSERT primer_respondiente.coincidencia_rnd_institucion (registro, coincidencia, orden, institucion)
    SELECT r.id, CONVERT(int, a.[key])+1, CONVERT(int, i.[key])+1, i.value
    FROM primer_respondiente.registro r
    CROSS APPLY OPENJSON(r.rnd_coincidencias) a
    CROSS APPLY OPENJSON(a.value, ''$.Instituciones'') i;

    ALTER TABLE primer_respondiente.registro DROP CONSTRAINT CK_registro_rnd_json;
    ALTER TABLE primer_respondiente.registro DROP COLUMN rnd_coincidencias;
');
    CREATE INDEX IX_respuesta_registro ON fiscalia.respuesta(registro, entrega);
END;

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
    (SELECT COUNT_BIG(*) FROM primer_respondiente.coincidencia_rnd) AS coincidencias_rnd;
