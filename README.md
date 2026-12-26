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

```sh
docker build -t couchdb-livesync .
docker run --rm -p 5984:5984 \
  -e COUCHDB_USER=satoru \
  -e COUCHDB_PASSWORD=secret \
  couchdb-livesync

# same Dockerfile, via the bake file; loads couchdb-livesync:dev
docker buildx bake
```

## Release

Published to `ghcr.io/suzaku/couchdb-livesync`. The image version is the CouchDB version, not a separate wrapper semver.

| Tag | Moves? | Meaning |
| --- | --- | --- |
| `3.5.4` | no | First publish of that upstream version |
| `3.5.4-r2` | no | Same CouchDB version, after a config or base-digest change |
| `sha-<gitsha>` | no | Always pushed |
| `3.5`, `3`, `latest` | yes | Newest `v*` release only |

`3.5.4` does not move when `-r2` is published. Track `3.5` or `latest` for rebuilds, or pin `-rN` / `sha-*`.

A release is a tag push. Merging to `main`, including a Renovate bump of the `FROM` digest, does not publish.

```sh
# first publish of the version currently pinned in the Dockerfile
git tag v3.5.4
git push origin v3.5.4

# later rebuild of that same CouchDB version
git tag v3.5.4-r2
git push origin v3.5.4-r2
```

The tag must match the `FROM` version (`v3.5.4` or `v3.5.4-rN` for `couchdb:3.5.4`). The workflow builds `linux/amd64` and `linux/arm64`, pushes the manifest, signs it with keyless cosign, and opens a GitHub Release.

Do not move a tag (`git tag -f`). To retry a failed publish, re-run the tag workflow. `workflow_dispatch` rebuilds an existing tag and refuses to overwrite GHCR unless **force** is enabled. A rebuild is a new image digest, because provenance includes the build.

The first push creates a private GHCR package. In the package settings, link it to this repo and set visibility to public if pulls should be anonymous.

To deploy a published image instead of building on Fly: `fly deploy --image ghcr.io/suzaku/couchdb-livesync:3.5`.

Renovate opens the base-image bump PRs. Install the [Renovate GitHub App](https://github.com/apps/renovate) on the repo; `renovate.json` does nothing until then.
