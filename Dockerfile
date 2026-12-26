# CouchDB for Obsidian Self-hosted LiveSync.
#
# Local:
#   docker build -t couchdb-livesync .
#   docker buildx bake
#
# The FROM digest is the release pin. Renovate may bump it; publishing
# still requires a v* tag. See README.
#
# Deploy-time configuration is only:
#   COUCHDB_USER      (fly.toml [env], or -e)
#   COUCHDB_PASSWORD  (fly secret, or -e)

FROM couchdb:3.5.4@sha256:5f8a06dd9abc87a90bebd86aee882d402314d68ebc3149b916f82677d63ade8e

LABEL org.opencontainers.image.title="couchdb-livesync" \
    org.opencontainers.image.description="CouchDB with Obsidian LiveSync settings baked in" \
    org.opencontainers.image.source="https://github.com/suzaku/couchdb-livesync" \
    org.opencontainers.image.url="https://github.com/suzaku/couchdb-livesync"

COPY livesync.ini /opt/couchdb/etc/local.d/livesync.ini
COPY entrypoint.sh /usr/local/bin/livesync-entrypoint.sh

# Completely replaces the default ini chain. persistence.ini is last so
# runtime writes survive container replacement. The entrypoint creates it.
ENV ERL_FLAGS="-couch_ini /opt/couchdb/etc/default.ini /opt/couchdb/etc/default.d/ /opt/couchdb/etc/local.d /opt/couchdb/etc/local.ini /opt/couchdb/data/persistence.ini"

RUN chmod 644 /opt/couchdb/etc/local.d/livesync.ini \
    && chmod 755 /usr/local/bin/livesync-entrypoint.sh

ENTRYPOINT ["tini", "--", "/usr/local/bin/livesync-entrypoint.sh"]
CMD ["/opt/couchdb/bin/couchdb"]
