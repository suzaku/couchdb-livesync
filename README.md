# LiveSync CouchDB image

CouchDB 3.5.4 with the [Self-hosted LiveSync Fly.io setup](https://github.com/vrtmrz/obsidian-livesync/blob/main/docs/setup_flyio.md) already applied. After `fly deploy`, skip the cluster-setup and configuration curls.

## What is already set

| Setting | Value |
| --- | --- |
| Single node | `single_node = true`, `cluster.n = 1` (creates `_users` and `_replicator`) |
| Auth | `require_valid_user` on `chttpd` and `chttpd_auth`. `/_up` stays public (`require_valid_user_except_for_up`) so a health check does not need the password |
| CORS | enabled, credentials on, origins `app://obsidian.md`, `capacitor://localhost`, `http://localhost` |
| Sizes | 50 MB documents, 4 GB HTTP requests |
| Bind | image default `any` (do not override to localhost) |

The admin user is still created at startup from `COUCHDB_USER` and `COUCHDB_PASSWORD`. The plugin creates the database (usually `obsidiannotes`) on first sync.

`uuid`, the auth secret, and the hashed admin password are written to `/opt/couchdb/data/persistence.ini` on the volume, so they survive a new machine.

## Deploy

`COUCHDB_USER` is already in `fly.toml`. Set the password as a secret, then deploy:

```sh
fly secrets set COUCHDB_PASSWORD='<password>'
fly deploy
```

Changing `COUCHDB_PASSWORD` after the first successful boot does not replace the hash already stored in `persistence.ini`. Update it in CouchDB first (Fauxton or the `_config` API), then update the secret.

## Local build

From the repo root:

```sh
docker build -f couchdb-livesync/Dockerfile -t couchdb-livesync .
docker run --rm -p 5984:5984 \
  -e COUCHDB_USER=satoru \
  -e COUCHDB_PASSWORD=secret \
  couchdb-livesync
```
