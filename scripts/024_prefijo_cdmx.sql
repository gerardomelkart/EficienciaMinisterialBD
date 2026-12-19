-- El folio RND usa CX para Ciudad de México. Conservar la clave RENAPO DF.
SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.configuracion_historica','U') IS NULL
    THROW 51024, 'Verifique la base y la migración de carga histórica.', 1;

INSERT catalogo.entidad_alias(valor,id_entidad)
SELECT N'CX', id FROM catalogo.entidad
WHERE siglas_renapo='DF' AND permite_captura=1 AND activo=1
AND NOT EXISTS (SELECT 1 FROM catalogo.entidad_alias WHERE valor=N'CX');
