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

# nginx forwards /api/v1/admin/* to the admin server, including the heartbeat
# endpoint, which needs no sign-in. Anyone could use it to add fake servers to
# the admin panel's service list. RAGFlow's own heartbeats go straight to port
# 9381, not through nginx, so block the path on the public port.
RUN sed -i 's|^\(\s*server_name _;\)$|\1\n    location = /api/v1/admin/reports { return 404; }|' /etc/nginx/conf.d/ragflow.conf \
 && grep -q 'location = /api/v1/admin/reports' /etc/nginx/conf.d/ragflow.conf

COPY --chmod=755 render-start.sh /ragflow/render-start.sh

ENTRYPOINT ["/ragflow/render-start.sh"]
