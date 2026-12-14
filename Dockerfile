# RAGFlow on Render: https://github.com/infiniflow/ragflow
#
# The official image runs nginx (web UI on port 80, which also forwards /api/*)
# and the RAGFlow server. Its entrypoint builds conf/service_conf.yaml from
# environment variables set in render.yaml.
FROM infiniflow/ragflow:v1.1.0

# The cache section always sends a password, and an empty REDIS_PASSWORD falls
# back to upstream's shared default. Render Key Value accepts private-network
# connections without one, so make the default empty instead.
RUN sed -i "s/\${REDIS_PASSWORD:-infini_rag_flow}/\${REDIS_PASSWORD:-}/" conf/service_conf.yaml.template \
 && grep -q "password: '\${REDIS_PASSWORD:-}'" conf/service_conf.yaml.template

COPY --chmod=755 render-start.sh /ragflow/render-start.sh

ENTRYPOINT ["/ragflow/render-start.sh"]
