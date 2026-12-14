# MySQL for RAGFlow (users, knowledge bases, documents and settings), reachable
# only on Render's private network. RAGFlow 1.x doesn't support Postgres for
# metadata, so this can't be Render Postgres.
FROM mysql:8.0.40

# Flags match upstream's Docker Compose file, except:
# - datadir is a subfolder of the disk, because MySQL won't initialize a folder
#   that already contains the disk's lost+found
# - a smaller InnoDB buffer pool, sized for a 2 GB instance
# The database itself comes from MYSQL_DATABASE in render.yaml.
CMD ["mysqld", \
     "--datadir=/var/lib/mysql/data", \
     "--max_connections=1000", \
     "--character-set-server=utf8mb4", \
     "--collation-server=utf8mb4_unicode_ci", \
     "--default-authentication-plugin=mysql_native_password", \
     "--tls_version=TLSv1.2,TLSv1.3", \
     "--binlog_expire_logs_seconds=604800", \
     "--innodb-buffer-pool-size=512M", \
     "--innodb-redo-log-capacity=512M"]
