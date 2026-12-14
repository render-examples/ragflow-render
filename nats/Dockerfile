# NATS with JetStream: RAGFlow's task queue (document parsing jobs), reachable
# only on Render's private network. Same version and flags as upstream.
FROM nats:2.14.2

CMD ["-js", "-sd", "/data/jetstream", "--http_port", "8222"]
