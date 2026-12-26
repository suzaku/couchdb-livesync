# CouchDB for Obsidian Self-hosted LiveSync.
#
# Build context is the repo root (what `fly deploy` uploads):
#   docker build -f couchdb-livesync/Dockerfile -t couchdb-livesync .
#
# Deploy-time configuration is only:
#   COUCHDB_USER      (fly.toml [env], or -e)
#   COUCHDB_PASSWORD  (fly secret, or -e)

FROM couchdb:3.5.4

COPY couchdb-livesync/livesync.ini /opt/couchdb/etc/local.d/livesync.ini
COPY couchdb-livesync/entrypoint.sh /usr/local/bin/livesync-entrypoint.sh

# Completely replaces the default ini chain. persistence.ini is last so
# runtime writes survive container replacement. The entrypoint creates it.
ENV ERL_FLAGS="-couch_ini /opt/couchdb/etc/default.ini /opt/couchdb/etc/default.d/ /opt/couchdb/etc/local.d /opt/couchdb/etc/local.ini /opt/couchdb/data/persistence.ini"

RUN chmod 644 /opt/couchdb/etc/local.d/livesync.ini \
    && chmod 755 /usr/local/bin/livesync-entrypoint.sh

ENTRYPOINT ["tini", "--", "/usr/local/bin/livesync-entrypoint.sh"]
CMD ["/opt/couchdb/bin/couchdb"]
