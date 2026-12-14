# RAGFlow on Render

Deploy [RAGFlow](https://github.com/infiniflow/ragflow) to Render with one click. RAGFlow is an open-source retrieval-augmented generation (RAG) engine. You upload documents to datasets, and RAGFlow parses them, including complex PDFs with multi-column layouts, tables and scanned pages. You can inspect and fix the resulting chunks, then chat with an AI model that answers from your documents and cites them. It also has an agent and workflow builder, and works with OpenAI, Anthropic, Google, Ollama and many other AI providers.

[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/render-examples/ragflow-render)

> [!IMPORTANT]
> This is a large stack: six Render resources, three of them on Standard plans or above, plus 55 GB of disks. Check [Render's pricing](https://render.com/pricing) before you deploy.

## What gets deployed

| Resource | Type | Plan | Purpose |
| --- | --- | --- | --- |
| `ragflow` | Web service (Docker) | Pro Plus | Web UI, API, admin panel, and document parsing |
| `ragflow-elasticsearch` | Private service (Docker) | Pro | Full-text and vector search index, with a 20 GB disk |
| `ragflow-mysql` | Private service (Docker) | Standard | Users, datasets, documents, chats and settings, with a 10 GB disk |
| `ragflow-minio` | Private service (Docker) | Starter | S3-compatible storage for uploaded files and extracted images, with a 20 GB disk |
| `ragflow-nats` | Private service (Docker) | Starter | Task queue for document parsing, with a 5 GB disk |
| `ragflow-cache` | Key Value | Starter | Cache, locks and session state |

This is upstream's Docker Compose stack, mapped to Render. `ragflow` runs the official `infiniflow/ragflow` image with two small patches and a start script ([`render-start.sh`](render-start.sh)). The private services run the same versions as upstream's Compose file, with generated passwords and Render disks. Only `ragflow` has a public URL.

About the plans:

- **`ragflow`:** document parsing is CPU-bound, and upstream asks for at least 4 CPUs. Pro Plus has 4 CPUs and 8 GB. Parsing a 15-page PDF peaked at about 1.2 GB in testing, so for light use you can drop to Pro (2 CPUs, 4 GB), with slower parsing.
- **`ragflow-elasticsearch`:** runs with a 2 GB Java heap and peaked at about 2.9 GB in testing.
- **`ragflow-mysql`:** uses a 512 MB InnoDB buffer pool, which doesn't fit in Starter's 512 MB.

## Deploy

1. Click **Deploy to Render**, then **Deploy Blueprint**. No values are needed up front. The first deploy takes 10 to 15 minutes, because the RAGFlow image is several GB. Render creates the private services first, then `ragflow`.
2. When `ragflow` is live, open its **Environment** tab and copy the generated `DEFAULT_SUPERUSER_PASSWORD`.
3. Open `<your ragflow URL>/admin` and sign in as `admin@ragflow.io` with that password. This is the **admin panel**.
4. Under **Users**, create an account for yourself and for anyone else who needs access. Self-service sign-up is turned off.
5. Open the `ragflow` URL and sign in with the account you created.
6. Open your avatar → **Models**, add an AI provider with your API key, then use **Set default models** to pick a chat model and an embedding model. Without an embedding model, documents can't be parsed.
7. Create a dataset, upload documents, and click **Parse**. Then create a chat assistant and attach the dataset.

> [!NOTE]
> The superuser account can only sign in to the admin panel. Signing in to the main app with it fails with "super admin should not login to this page". Use the admin panel to create a regular account for yourself.

To change the superuser email, set `DEFAULT_SUPERUSER_EMAIL` before the first deploy. Both it and `DEFAULT_SUPERUSER_PASSWORD` only take effect when the first superuser is created. Changing them later does nothing; change the password in the admin panel instead.

## Security defaults

This template changes some upstream defaults, because a Render service has a public URL:

- **Generated passwords.** Upstream's Compose file uses the same default password, `infini_rag_flow`, for Elasticsearch, MySQL, MinIO and Redis. The Blueprint generates a separate password for each, and for the superuser.
- **Sign-up closed.** Upstream lets anyone with the URL create an account. The Blueprint sets `ENABLE_REGISTER` and `REGISTER_ENABLED` to `0`, so only the admin can create accounts. Set both to `1` to allow sign-up.
- **Stable signing and encryption keys.** The Blueprint generates `RAGFLOW_SECRET_KEY`, which signs sign-in sessions. The start script derives `RAGFLOW_CONNECTOR_KEY`, which encrypts saved data source credentials (Notion, Confluence, S3 and others), from the generated `RAGFLOW_CONNECTOR_KEY_SEED`. Don't change the seed after connecting data sources, or saved credentials can't be decrypted.
- **Unauthenticated admin endpoint blocked.** Upstream's nginx exposes `POST /api/v1/admin/reports`, which RAGFlow's servers use to report heartbeats to the admin panel. It needs no sign-in, so anyone could add fake servers to the admin panel's service list. The [`Dockerfile`](Dockerfile) returns 404 for that path on the public port. RAGFlow's own heartbeats go straight to the admin server's internal port, so they still work.
- **Private backends.** Elasticsearch, MySQL, MinIO and NATS are private services, and Key Value only accepts connections from Render's private network. Only services in the same workspace and region can reach them.

## Use the API

RAGFlow's HTTP API is under `/api/v1` on the same URL. Create an API key in the main app under your avatar → **API**, then:

```sh
export RAGFLOW_URL=https://<your-service>.onrender.com
export RAGFLOW_API_KEY=<your API key>

curl -H "Authorization: Bearer $RAGFLOW_API_KEY" "$RAGFLOW_URL/api/v1/datasets"
```

> [!NOTE]
> Upstream's [HTTP API reference](https://github.com/infiniflow/ragflow/blob/main/docs/references/http_api_reference.md) tracks the main branch and can be ahead of the released image. For example, in v1.1.0, creating a dataset needs `"parse_type": 1` and `"parser_id": "general"`, and the documented `chunk_method` field is rejected. If a request fails, check the reference for the release tag in [`Dockerfile`](Dockerfile).

## Data and backups

- Users, datasets, document records, chat assistants and settings, including AI provider keys, are in MySQL, on the `mysql-data` disk.
- Uploaded files and images extracted from them are in MinIO, on the `minio-data` disk.
- Parsed chunks and their embeddings are in Elasticsearch, on the `elasticsearch-data` disk. If you lose this index, you can rebuild it by parsing the documents again.
- Pending parsing jobs are in NATS, on the `nats-data` disk.

Render takes daily snapshots of each disk. A service with a disk runs as a single instance and can't scale horizontally. Paid Key Value plans persist the cache to disk, but nothing in it needs a backup.

## Things to know

- **Redeploys of the private services.** A service with a disk stops before its new version starts, so it's briefly unreachable during a deploy. If a Blueprint sync redeploys `ragflow-mysql` while `ragflow` is starting, `ragflow` can fail to start with `lookup ragflow-mysql... no such host`. Redeploy `ragflow` once the private services are live.
- **NATS log noise after a deploy.** For about 15 minutes after `ragflow-nats` deploys, its log shows a `Client parser ERROR` line every second. That's Render's port scan sending HTTP requests to the NATS client port. It's harmless and stops by itself.
- **Health check.** Render checks `/api/v1/system/ping`, which needs no sign-in.

## Upgrade

Change the image tag in [`Dockerfile`](Dockerfile) and push. RAGFlow runs its database migrations at startup. Read the [release notes](https://github.com/infiniflow/ragflow/releases) first, and compare upstream's [`docker/docker-compose-base.yml`](https://github.com/infiniflow/ragflow/blob/main/docker/docker-compose-base.yml) for the new tag with the versions in this repo's private service Dockerfiles. The Dockerfile's two patches fail the build if upstream changes the lines they edit, so you'll notice if one needs updating.

## License

This template is MIT licensed. RAGFlow is [Apache-2.0 licensed](https://github.com/infiniflow/ragflow/blob/main/LICENSE). The private services use their upstream images under their own licenses: Elasticsearch 8.11 under the Elastic License 2.0 or SSPL, MySQL under GPL-2.0, the MinIO build ([`pgsty/silo`](https://github.com/pgsty/silo)) under AGPL-3.0, and NATS under Apache-2.0.
