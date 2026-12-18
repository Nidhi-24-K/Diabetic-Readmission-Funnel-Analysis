CREATE SCHEMA IF NOT EXISTS raw;

CREATE SCHEMA IF NOT EXISTS clean;

CREATE SCHEMA IF NOT EXISTS analytical_tables;

-- check if they exist
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name IN ('raw', 'clean', 'analytical_tables');