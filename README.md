# Laboratorio Big Data: HDFS + YARN + MapReduce + Hive

Clúster Hadoop 3.4.1 en Docker con Hive 4.0.1 y su metastore en PostgreSQL 16.
Permite consultar con HiveQL ficheros guardados en HDFS; cada consulta se
ejecuta como uno o varios trabajos MapReduce en YARN.

Autora: Laura Alonso Borbolla

## Idea clave
PostgreSQL solo guarda **metadatos** (bases de datos, tablas, columnas, formato
y ruta LOCATION). Los **datos** viven en HDFS. Si se borra el catálogo, los
ficheros de HDFS siguen ahí.

## Servicios, imágenes y puertos
| Servicio | Imagen | Puerto | Función |
|---|---|---|---|
| namenode | apache/hadoop:3.4.1 | 9870 (web) | HDFS: metadatos de ficheros |
| datanode | apache/hadoop:3.4.1 | - | HDFS: bloques de datos |
| resourcemanager | apache/hadoop:3.4.1 | 8088 (web) | YARN: reparte recursos |
| nodemanager | apache/hadoop:3.4.1 | - | YARN: ejecuta los contenedores |
| historyserver | apache/hadoop:3.4.1 | 19888 (web) | Historial de jobs MapReduce |
| hive-metastore-db | postgres:16 | 5432 | Catálogo del metastore |
| hive-metastore | apache/hive:4.0.1 | 9083 (Thrift) | Expone el catálogo |
| hive-server2 | apache/hive:4.0.1 | 10000 (JDBC), 10002 (web) | Recibe HiveQL (Beeline) |
| hadoop-libs | apache/hadoop:3.4.1 | - | Una sola pasada: copia Hadoop 3.4.1 y conf/ al volumen de Hive |

Interfaces web:
- NameNode: http://localhost:9870
- YARN: http://localhost:8088
- JobHistory: http://localhost:19888
- HiveServer2: http://localhost:10002

## Estructura
```
docker-compose.yml   servicios del clúster
conf/                core, hdfs, yarn, mapred, hive-site.xml y hive-log4j2.properties
jars/postgresql.jar  driver JDBC de PostgreSQL (la imagen de Hive no lo trae)
sql/                 scripts HiveQL
data_sample/         texto de ejemplo (fortunata_y_jacinta.txt)
data/                datos del clúster (NO se versiona)
```

## Arrancar
```bash
docker compose up -d
docker compose ps -a
```
Orden y tiempos de espera:
1. HDFS y YARN arrancan primero.
2. hadoop-libs copia Hadoop y la configuración y termina con `Exited (0)`.
3. PostgreSQL tarda unos 10 s.
4. El metastore tarda unos 20 s (la primera vez crea el esquema).
5. HiveServer2 tarda unos 2 minutos en abrir el puerto 10000.

Comprobar que Hive responde:
```bash
docker compose exec -T hive-server2 beeline -u 'jdbc:hive2://hive-server2:10000' -n hive -e 'SELECT 1'
```

## Subir el texto a HDFS
```bash
docker compose exec namenode hdfs dfsadmin -safemode wait
docker compose exec namenode hdfs dfs -mkdir -p /data/input
docker compose exec -T namenode hdfs dfs -put -f - /data/input/fortunata_y_jacinta.txt < data_sample/fortunata_y_jacinta.txt
docker compose exec namenode hdfs dfs -ls /data/input
```
`/data/input` debe contener solo este fichero, porque Hive lee todo lo que hay en esa carpeta.

## Ejecutar el script HiveQL
```bash
docker compose exec -T -e LANG=C.UTF-8 -e LC_ALL=C.UTF-8 hive-server2 beeline -u 'jdbc:hive2://hive-server2:10000' -n hive -f /sql/01_fortunata_hiveql.sql
```
Sesión interactiva:
```bash
docker compose exec -it hive-server2 beeline -u 'jdbc:hive2://hive-server2:10000' -n hive
```

## Parar
```bash
docker compose down
```

## Resetear desde cero (borra HDFS y el catálogo)
```bash
docker compose down -v
sudo rm -rf data
```
