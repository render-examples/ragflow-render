#!/bin/bash
# Render start script for RAGFlow. Fills in settings that render.yaml can't
# express directly, then runs the image's own entrypoint.
set -euo pipefail

# RAGFlow encrypts data source credentials (Notion, Confluence, S3 and so on)
# with a 32-byte base64 key. Derive a stable one from the generated seed.
if [[ -z "${RAGFLOW_CONNECTOR_KEY:-}" && -n "${RAGFLOW_CONNECTOR_KEY_SEED:-}" ]]; then
  hex=$(printf '%s' "$RAGFLOW_CONNECTOR_KEY_SEED" | sha256sum | cut -c1-64)
  RAGFLOW_CONNECTOR_KEY=$(printf '%b' "$(sed 's/../\\x&/g' <<<"$hex")" | base64 -w0)
  export RAGFLOW_CONNECTOR_KEY
fi
unset RAGFLOW_CONNECTOR_KEY_SEED

cd /ragflow
exec ./entrypoint.sh "$@"
