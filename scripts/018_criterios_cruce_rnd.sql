-- Ejecutar en la base de Eficiencia Ministerial del ambiente.
SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.coincidencia_rnd', 'U') IS NULL
    THROW 51018, 'Seleccione la base relacional de Eficiencia Ministerial del ambiente.', 1;
BEGIN TRANSACTION;

IF OBJECT_ID('catalogo.criterios_cruce_rnd','U') IS NULL
    CREATE TABLE catalogo.criterios_cruce_rnd (
        id tinyint PRIMARY KEY CHECK (id=1),
        desde_rnd date NOT NULL,
        inicio_historico date NOT NULL,
        dias_anticipacion int NOT NULL CHECK (dias_anticipacion BETWEEN 0 AND 365),
        dias_detencion int NOT NULL CHECK (dias_detencion BETWEEN 0 AND 31),
        letras_minimas int NOT NULL CHECK (letras_minimas BETWEEN 1 AND 300),
        distancia_nombre int NOT NULL CHECK (distancia_nombre BETWEEN 0 AND 20),
        distancia_fonetica int NOT NULL CHECK (distancia_fonetica BETWEEN 0 AND 20),
        porcentaje_distancia int NOT NULL CHECK (porcentaje_distancia BETWEEN 0 AND 100),
        porcentaje_palabras int NOT NULL CHECK (porcentaje_palabras BETWEEN 1 AND 100),
        distancia_palabra int NOT NULL CHECK (distancia_palabra BETWEEN 0 AND 5),
        distancia_contenido int NOT NULL CHECK (distancia_contenido BETWEEN 0 AND 30),
        CHECK (inicio_historico>=desde_rnd)
    );
IF NOT EXISTS (SELECT 1 FROM catalogo.criterios_cruce_rnd WHERE id=1)
    INSERT catalogo.criterios_cruce_rnd
        (id,desde_rnd,inicio_historico,dias_anticipacion,dias_detencion,letras_minimas,distancia_nombre,
         distancia_fonetica,porcentaje_distancia,porcentaje_palabras,distancia_palabra,distancia_contenido)
    VALUES (1,'20250101','20250613',7,25,6,2,5,25,75,1,10);

IF OBJECT_ID('catalogo.sin_dato_rnd','U') IS NULL
    CREATE TABLE catalogo.sin_dato_rnd (valor nvarchar(80) PRIMARY KEY);
INSERT catalogo.sin_dato_rnd(valor)
SELECT v.valor FROM (VALUES (N'SIN INFORMACION'),(N'NO PROPORCIONO'),(N'NO PROPORCIONADO'),
    (N'NO SE PROPORCIONA'),(N'SIN FOLIO'),(N'FALLA EN EL SISTEMA'),(N'SIN NOMBRE'),
    (N'SE DESCONOCE'),(N'DESCONOCIDO'),(N'NO DISPONIBLE')) v(valor)
WHERE NOT EXISTS (SELECT 1 FROM catalogo.sin_dato_rnd s WHERE s.valor=v.valor);

IF OBJECT_ID('catalogo.correccion_entidad_folio_rnd','U') IS NULL
    CREATE TABLE catalogo.correccion_entidad_folio_rnd (
        entidad tinyint NOT NULL REFERENCES catalogo.entidad(id),
        capturada char(2) NOT NULL, correcta char(2) NOT NULL,
        PRIMARY KEY(entidad,capturada)
    );
INSERT catalogo.correccion_entidad_folio_rnd(entidad,capturada,correcta)
SELECT e.id,'VS','VZ' FROM catalogo.entidad e WHERE e.siglas_renapo='VZ'
    AND NOT EXISTS (SELECT 1 FROM catalogo.correccion_entidad_folio_rnd c WHERE c.entidad=e.id AND c.capturada='VS');
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('primer_respondiente.coincidencia_rnd')
    AND name='IX_coincidencia_rnd_folio')
    CREATE INDEX IX_coincidencia_rnd_folio ON primer_respondiente.coincidencia_rnd(folio,registro);
COMMIT;
