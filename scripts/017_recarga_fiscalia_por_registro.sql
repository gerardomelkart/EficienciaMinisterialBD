SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID('fiscalia.aviso_recarga', 'U') IS NULL
BEGIN
    CREATE TABLE fiscalia.aviso_recarga(
        id bigint IDENTITY PRIMARY KEY,
        entrega bigint NOT NULL,
        registro bigint NOT NULL,
        motivo varchar(24) NOT NULL CHECK(motivo IN ('REAPERTURA_PR','CAMBIO_RND')),
        fecha datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_aviso_recarga_respuesta FOREIGN KEY(entrega,registro)
            REFERENCES fiscalia.respuesta(entrega,registro) ON DELETE CASCADE
    );
    CREATE INDEX IX_aviso_recarga_registro ON fiscalia.aviso_recarga(registro,id DESC);
END;

COMMIT;
