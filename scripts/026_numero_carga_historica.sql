-- Asignar números estables a las cargas ya confirmadas y reservar uno por previo.
SET XACT_ABORT ON;
IF OBJECT_ID('primer_respondiente.historico_lote','U') IS NULL
    THROW 51026, 'Revise la base y las migraciones del histórico.', 1;
BEGIN TRANSACTION;
IF OBJECT_ID('primer_respondiente.numero_historico','SO') IS NULL
    EXEC('CREATE SEQUENCE primer_respondiente.numero_historico AS bigint START WITH 1 INCREMENT BY 1');
IF COL_LENGTH('primer_respondiente.historico_lote','numero') IS NULL
BEGIN
    EXEC('ALTER TABLE primer_respondiente.historico_lote ADD numero bigint NOT NULL
        CONSTRAINT DF_historico_numero DEFAULT (NEXT VALUE FOR primer_respondiente.numero_historico) WITH VALUES');
    EXEC('CREATE UNIQUE INDEX UX_historico_numero ON primer_respondiente.historico_lote(numero)');
END;
COMMIT;
