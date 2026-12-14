# Elasticsearch for RAGFlow (full-text and vector search), reachable only on
# Render's private network. Same version as upstream's Docker Compose setup.
FROM elasticsearch:8.11.3

USER root
COPY --chmod=755 render-start.sh /usr/local/bin/render-start.sh

ENTRYPOINT ["/usr/local/bin/render-start.sh"]
