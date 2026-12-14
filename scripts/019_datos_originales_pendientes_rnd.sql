-- Aplicar después de 018 en Eficiencia Ministerial, antes de actualizar la API.
SET XACT_ABORT ON;
IF OBJECT_ID('catalogo.criterios_cruce_rnd', 'U') IS NULL
    OR COL_LENGTH('primer_respondiente.registro', 'folio_rnd_original') IS NULL
    THROW 51019, 'Verifique la base de Eficiencia Ministerial y la instalación hasta el script 018.', 1;

BEGIN TRANSACTION;
-- La API inicializa estas columnas en la carga. En registros anteriores conserva
-- el último valor conocido justo antes de la primera actualización de pendientes.
IF COL_LENGTH('primer_respondiente.registro', 'nombre_detenido_original') IS NULL
    ALTER TABLE primer_respondiente.registro ADD nombre_detenido_original nvarchar(300) NULL;
IF COL_LENGTH('primer_respondiente.registro', 'fecha_detencion_original') IS NULL
    ALTER TABLE primer_respondiente.registro ADD fecha_detencion_original date NULL;
IF COL_LENGTH('primer_respondiente.registro', 'entidad_original') IS NULL
    ALTER TABLE primer_respondiente.registro ADD entidad_original tinyint NULL
        CONSTRAINT FK_registro_entidad_original REFERENCES catalogo.entidad(id);
COMMIT;
