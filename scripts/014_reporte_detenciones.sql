SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF COL_LENGTH('primer_respondiente.registro', 'delito_detencion') IS NULL
    ALTER TABLE primer_respondiente.registro ADD delito_detencion nvarchar(500) NULL;
IF COL_LENGTH('primer_respondiente.registro', 'folio_rnd_original') IS NULL
    ALTER TABLE primer_respondiente.registro ADD folio_rnd_original nvarchar(40) NULL;

COMMIT TRANSACTION;
