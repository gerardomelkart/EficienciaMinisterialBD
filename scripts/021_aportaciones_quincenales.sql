-- Ejecutar en Eficiencia Ministerial antes de publicar la API.
SET XACT_ABORT ON;
IF COL_LENGTH('primer_respondiente.carga','reabierta') IS NULL
    THROW 51021, 'Verifique la base de Eficiencia Ministerial y las migraciones anteriores.', 1;

IF OBJECT_ID('primer_respondiente.aportacion','U') IS NULL
BEGIN
    CREATE TABLE primer_respondiente.aportacion
    (
        lote uniqueidentifier NOT NULL PRIMARY KEY REFERENCES primer_respondiente.carga(id),
        entrega uniqueidentifier NOT NULL REFERENCES primer_respondiente.carga(id),
        total_anterior int NOT NULL,
        ultima_consulta datetime2 NULL,
        reposicion bit NOT NULL,
        aplicada_utc datetime2 NULL,
        desplazamiento int NULL,
        CHECK (lote <> entrega AND total_anterior > 0),
        CHECK (desplazamiento IS NULL OR (reposicion = 0 AND desplazamiento >= 0))
    );
    CREATE INDEX IX_aportacion_entrega ON primer_respondiente.aportacion(entrega, aplicada_utc);
END;

-- La fecha de entrega determina la ventana, no la fecha de detención.
EXEC(N'CREATE OR ALTER VIEW primer_respondiente.periodo_operable AS
    SELECT p.id, p.inicio, p.fin
    FROM primer_respondiente.periodo p
    CROSS APPLY (SELECT CONVERT(date,SYSUTCDATETIME() AT TIME ZONE ''UTC'' AT TIME ZONE ''Central Standard Time (Mexico)'')) d(hoy)
    WHERE p.habilitado=1 AND p.inicio BETWEEN DATEFROMPARTS(YEAR(d.hoy)-1,1,1) AND d.hoy;');
