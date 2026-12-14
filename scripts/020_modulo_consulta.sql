-- Ejecutar en Eficiencia Ministerial antes de publicar la API.
SET XACT_ABORT ON;
IF OBJECT_ID('seguridad.usuario_acceso','U') IS NULL
    THROW 51020, 'Verifique la base de Eficiencia Ministerial.', 1;
BEGIN TRANSACTION;
IF COL_LENGTH('seguridad.usuario_acceso','modulo_consulta') IS NULL
BEGIN
    ALTER TABLE seguridad.usuario_acceso ADD modulo_consulta varchar(20) NULL;
    EXEC(N'UPDATE a SET modulo_consulta = CASE
        WHEN a.institucion IS NULL THEN ''AMBOS''
        WHEN i.tipo = ''CORPORACION'' THEN ''PRIMER_RESPONDIENTE''
        ELSE ''FISCALIA'' END,
        institucion = CASE WHEN i.tipo = ''CORPORACION'' THEN a.institucion END
        FROM seguridad.usuario_acceso a LEFT JOIN catalogo.institucion i ON i.codigo=a.institucion
        WHERE a.rol=''CONSULTA'';');
    EXEC(N'ALTER TABLE seguridad.usuario_acceso ADD CONSTRAINT CK_acceso_modulo_consulta CHECK (
        (rol<>''CONSULTA'' AND modulo_consulta IS NULL) OR
        (rol=''CONSULTA'' AND modulo_consulta IS NOT NULL AND
          (modulo_consulta=''PRIMER_RESPONDIENTE'' OR
          (modulo_consulta IN (''FISCALIA'',''AMBOS'') AND institucion IS NULL))));');
    EXEC(N'CREATE UNIQUE INDEX UX_usuario_acceso ON seguridad.usuario_acceso
        (id_usuario,rol,institucion,ambito,entidad,modulo_consulta) WITH (DROP_EXISTING=ON);');
END;
COMMIT;
