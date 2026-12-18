-- Eficiencia Ministerial. Aplicar después de 021 en cada ambiente.
SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.periodo_operable','V') IS NULL
    OR OBJECT_ID('primer_respondiente.aportacion','U') IS NULL
    OR OBJECT_ID('catalogo.criterios_cruce_rnd','U') IS NULL
    OR OBJECT_ID('catalogo.entidad_alias','U') IS NULL
    THROW 51022, 'Verifique la base de Eficiencia Ministerial y las migraciones hasta 021.', 1;

BEGIN TRANSACTION;

-- Abreviaturas encontradas en el archivo de origen. Respetar equivalencias locales.
INSERT catalogo.entidad_alias(valor,id_entidad)
SELECT a.valor,e.id
FROM (VALUES (N'EDOMEX',N'MC'),(N'B.C.S.',N'BS'),(N'Q. ROO',N'QR')) a(valor,renapo)
JOIN catalogo.entidad e ON e.siglas_renapo=a.renapo AND e.permite_captura=1 AND e.activo=1
WHERE NOT EXISTS (SELECT 1 FROM catalogo.entidad_alias actual WHERE actual.valor=a.valor);

IF OBJECT_ID('primer_respondiente.configuracion_historica','U') IS NULL
BEGIN
    CREATE TABLE primer_respondiente.configuracion_historica
    (
        id tinyint NOT NULL PRIMARY KEY CHECK (id=1),
        habilitada bit NOT NULL,
        limite_filas int NOT NULL CHECK (limite_filas BETWEEN 1 AND 1048575),
        version rowversion NOT NULL
    );
    INSERT primer_respondiente.configuracion_historica(id,habilitada,limite_filas) VALUES(1,0,100000);
END;

IF OBJECT_ID('primer_respondiente.historico_lote','U') IS NULL
BEGIN
    CREATE TABLE primer_respondiente.historico_lote
    (
        id uniqueidentifier NOT NULL PRIMARY KEY,
        usuario int NOT NULL REFERENCES seguridad.usuario(id),
        archivo nvarchar(255) NOT NULL,
        sha256 char(64) NOT NULL UNIQUE,
        total int NOT NULL CHECK(total>0),
        confirmado_utc datetime2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;

-- Una fila de origen por cada fila no vacía. Sólo las integradas apuntan al registro
-- operativo. La corrección enlaza una fila nueva con la anterior, sin sobrescribirla.
IF OBJECT_ID('primer_respondiente.historico_fila','U') IS NULL
BEGIN
    CREATE TABLE primer_respondiente.historico_fila
    (
        lote uniqueidentifier NOT NULL REFERENCES primer_respondiente.historico_lote(id),
        fila int NOT NULL CHECK(fila>1),
        referencia uniqueidentifier NOT NULL UNIQUE DEFAULT NEWID(),
        corrige uniqueidentifier NULL REFERENCES primer_respondiente.historico_fila(referencia),
        huella binary(32) NOT NULL,
        corporacion nvarchar(max) NOT NULL,
        folio nvarchar(max) NOT NULL,
        fecha_original nvarchar(max) NOT NULL,
        fecha date NULL,
        autoridad nvarchar(max) NOT NULL,
        nombre nvarchar(max) NOT NULL,
        entidad nvarchar(max) NOT NULL,
        fuero nvarchar(max) NOT NULL,
        institucion varchar(20) NULL REFERENCES catalogo.institucion(codigo),
        periodo int NULL REFERENCES primer_respondiente.periodo(id),
        resultado varchar(16) NOT NULL CHECK(resultado IN ('INTEGRADA','INCOMPLETA','DUPLICADA','EXCLUIDA')),
        detalle nvarchar(max) NOT NULL,
        fuente varchar(64) NULL,
        fuente_fa varchar(64) NULL,
        estado_cruce varchar(24) NULL,
        metodo nvarchar(40) NULL,
        folio_localizado nvarchar(40) NULL,
        registro bigint NULL REFERENCES primer_respondiente.registro(id),
        PRIMARY KEY(lote,fila),
        CHECK((resultado='INTEGRADA' AND registro IS NOT NULL AND periodo IS NOT NULL AND institucion IS NOT NULL)
            OR (resultado<>'INTEGRADA' AND registro IS NULL))
    );
    CREATE UNIQUE INDEX UX_historico_corrige ON primer_respondiente.historico_fila(corrige) WHERE corrige IS NOT NULL;
    CREATE UNIQUE INDEX UX_historico_registro ON primer_respondiente.historico_fila(registro) WHERE registro IS NOT NULL;
    CREATE INDEX IX_historico_huella ON primer_respondiente.historico_fila(huella) INCLUDE(resultado,referencia);
END;
COMMIT;
