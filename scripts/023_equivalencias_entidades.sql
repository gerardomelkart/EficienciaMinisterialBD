-- Variantes de captura del histórico. Conservar las equivalencias locales.
SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.configuracion_historica','U') IS NULL
    OR OBJECT_ID('catalogo.entidad_alias','U') IS NULL
    THROW 51023, 'Verifique la base de Eficiencia Ministerial y las migraciones hasta 022.', 1;

INSERT catalogo.entidad_alias(valor,id_entidad)
SELECT v.valor,e.id
FROM (VALUES
    (N'GUERREO',12), (N'VERACURZ',30), (N'TABASCO.',27), (N'SINALOA.',25),
    (N'MEXICO.',15), (N'CDMX.',9), (N'YUCATAN.',31), (N'MORELOS.',17),
    (N'GUERRERO.',12), (N'TAMAULIPAS.',28), (N'PUEBLA.',21)
) v(valor,id_entidad)
JOIN catalogo.entidad e ON e.id=v.id_entidad AND e.activo=1 AND e.permite_captura=1
WHERE NOT EXISTS (SELECT 1 FROM catalogo.entidad_alias a WHERE a.valor=v.valor);
