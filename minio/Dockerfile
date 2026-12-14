# S3-compatible object storage for RAGFlow (uploaded files and parsed images),
# reachable only on Render's private network. This is the MinIO build that
# upstream's Docker Compose file uses. MINIO_ROOT_USER and MINIO_ROOT_PASSWORD
# come from render.yaml.
FROM pgsty/silo:RELEASE.2026-08-06T00-00-00Z

# A subfolder of the disk, so the disk's lost+found isn't listed as a bucket.
CMD ["server", "/data/minio"]
