SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.historico_fila','U') IS NULL
    THROW 51025, 'Verifique la base y la migración de carga histórica.', 1;

IF OBJECT_ID('catalogo.equivalencia_historica','U') IS NULL
    CREATE TABLE catalogo.equivalencia_historica(
        valor nvarchar(200) NOT NULL PRIMARY KEY,
        fuero varchar(2) NULL REFERENCES catalogo.fuero(codigo)
    );

-- Las leyendas sin código equivalen a un folio ausente solo en el histórico.
INSERT catalogo.equivalencia_historica(valor,fuero)
SELECT valor,fuero FROM (VALUES
    (N'FGR','FF'),(N'FURO COMUN','FC'),(N'FUERO COMMUN','FC'),(N'FUERON COMUN','FC'),
    (N'NO CUENTA CON FOLIO RND',NULL),
    (N'NO CUENTA CON FOLIO RND, SE CUENTA CON NOMBRE DEL DETENIDO',NULL),
    (N'NO SE PROPORCIONÓ FOLIO RND POR LA AUTORIDAD',NULL)
) v(valor,fuero)
WHERE NOT EXISTS (SELECT 1 FROM catalogo.equivalencia_historica a WHERE a.valor=v.valor);
