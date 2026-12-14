#!/bin/bash
# The Render disk is owned by root, and Elasticsearch refuses to run as root.
# Give the data folder to the elasticsearch user (uid 1000), then drop to it.
set -euo pipefail

DATA_DIR=/var/data/es
mkdir -p "$DATA_DIR"
chown -R 1000:0 "$DATA_DIR"

# Settings match upstream's Docker Compose file, plus:
# - path.data on the disk (a subfolder, so the disk's lost+found is ignored)
# - node.store.allow_mmap=false, because Render doesn't allow raising
#   vm.max_map_count, which memory-mapped index files rely on
exec setpriv --reuid=1000 --regid=0 --init-groups \
  /bin/tini -- /usr/local/bin/docker-entrypoint.sh eswrapper \
  -Enode.name=es01 \
  -Ediscovery.type=single-node \
  -Ebootstrap.memory_lock=false \
  -Expack.security.enabled=true \
  -Expack.security.http.ssl.enabled=false \
  -Expack.security.transport.ssl.enabled=false \
  -Ecluster.routing.allocation.disk.watermark.low=5gb \
  -Ecluster.routing.allocation.disk.watermark.high=3gb \
  -Ecluster.routing.allocation.disk.watermark.flood_stage=2gb \
  -Epath.data="$DATA_DIR" \
  -Enode.store.allow_mmap=false
