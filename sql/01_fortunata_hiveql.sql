-- 01_fortunata_hiveql.sql -> primeras consultas HiveQL sobre Fortunata y Jacinta
CREATE DATABASE IF NOT EXISTS lab;
USE lab;
-- Tabla EXTERNA: solo describe el fichero que ya esta en HDFS (no copia nada).
DROP TABLE IF EXISTS fortunata_ext;
CREATE EXTERNAL TABLE fortunata_ext (linea STRING)
LOCATION '/data/input';
DESCRIBE fortunata_ext;
-- (1) Cuantas lineas tiene el fichero? -> job MR con map + reduce.
SELECT COUNT(*) AS lineas FROM fortunata_ext;
-- (2) Lineas mas largas.
SELECT LENGTH(linea) AS caracteres, SUBSTR(linea, 1, 40) AS empieza_como
FROM fortunata_ext
ORDER BY caracteres DESC
LIMIT 5;
-- (3) El clasico word count: explode + split parten cada linea en palabras.
SELECT palabra, COUNT(*) AS apariciones
FROM fortunata_ext
LATERAL VIEW explode(split(linea, ' ')) t AS palabra
WHERE LENGTH(palabra) > 12
GROUP BY palabra
ORDER BY apariciones DESC, palabra
LIMIT 10;
