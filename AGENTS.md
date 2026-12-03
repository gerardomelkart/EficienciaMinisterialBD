# Eficiencia Ministerial BD

- Conserva los datos operativos en migraciones de despliegue. Revisa instancia, base de destino y scripts ya aplicados antes de ejecutar SQL.
- `scripts/015_datos_relacionales_dev.sql` es un reinicio explícito y destructivo de DEV. Exclúyelo de los despliegues rutinarios y de las instalaciones con datos que deban conservarse.
- Mantén el esquema relacional, las claves foráneas, los índices y los catálogos. No incluyas credenciales, respaldos ni datos personales.
