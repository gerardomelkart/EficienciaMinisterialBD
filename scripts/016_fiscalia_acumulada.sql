SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF COL_LENGTH('fiscalia.entrega', 'acumulada') IS NULL
    ALTER TABLE fiscalia.entrega ADD acumulada bit NOT NULL CONSTRAINT DF_entrega_acumulada DEFAULT 0;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('fiscalia.entrega') AND name='UX_entrega_vigente')
    DROP INDEX UX_entrega_vigente ON fiscalia.entrega;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('fiscalia.entrega') AND name='UX_entrega_periodica_vigente')
    EXEC(N'CREATE UNIQUE INDEX UX_entrega_periodica_vigente ON fiscalia.entrega(inicio,fin,entidad)
        WHERE vigente=1 AND acumulada=0;');

IF COL_LENGTH('fiscalia.respuesta', 'vigente') IS NULL
BEGIN
    ALTER TABLE fiscalia.respuesta ADD vigente bit NOT NULL CONSTRAINT DF_respuesta_vigente DEFAULT 1;
    EXEC(N';WITH versiones AS (
        SELECT s.entrega, s.registro, ROW_NUMBER() OVER (
            PARTITION BY s.registro ORDER BY t.vigente DESC,
                CASE WHEN t.entidad IS NULL THEN 1 ELSE 0 END, t.id DESC) AS orden,
            t.vigente AS entrega_vigente
        FROM fiscalia.respuesta s JOIN fiscalia.entrega t ON t.id=s.entrega
    )
    UPDATE s SET vigente=0
    FROM fiscalia.respuesta s JOIN versiones v ON v.entrega=s.entrega AND v.registro=s.registro
    WHERE v.orden>1 OR v.entrega_vigente=0;
    CREATE UNIQUE INDEX UX_respuesta_vigente ON fiscalia.respuesta(registro) WHERE vigente=1;');
    UPDATE fiscalia.entrega SET reabierta=0 WHERE reabierta=1;
END;

IF OBJECT_ID('fiscalia.configuracion', 'U') IS NULL
BEGIN
    CREATE TABLE fiscalia.configuracion(
        id tinyint NOT NULL PRIMARY KEY CHECK(id=1),
        actualizaciones_permitidas bit NOT NULL
    );
    INSERT fiscalia.configuracion VALUES(1, 0);
END;

EXEC(N'CREATE OR ALTER VIEW consulta.vw_respuestas_fiscalia AS
SELECT s.*, t.inicio, t.fin, t.entidad AS entidad_fiscalia, t.usuario, t.fecha
FROM fiscalia.respuesta s JOIN fiscalia.entrega t ON t.id=s.entrega
JOIN consulta.vw_detenciones r ON r.registro=s.registro
WHERE s.vigente=1 AND t.vigente=1');

COMMIT;
