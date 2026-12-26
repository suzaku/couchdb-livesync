#!/bin/bash
# Create the volume-backed config file, then hand off to the official entrypoint.
# CouchDB writes its uuid, auth secret, and hashed admin password to the last
# ini file in the chain. On Fly that file must live on the data volume or it
# is lost every time the machine is replaced.

set -euo pipefail

persistence="/opt/couchdb/data/persistence.ini"

mkdir -p /opt/couchdb/data
if ! touch "${persistence}"; then
    echo "couchdb-livesync: cannot create ${persistence}; is the data volume writable?" >&2
    exit 1
fi
chmod 644 "${persistence}"

exec /docker-entrypoint.sh "$@"
