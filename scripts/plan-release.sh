#!/usr/bin/env bash
# Resolve tags for one couchdb-livesync release.
#
#   scripts/plan-release.sh --check
#   scripts/plan-release.sh 3.5.4
#   scripts/plan-release.sh v3.5.4-r2
#
# Prints KEY=value lines. Also appends them to $GITHUB_OUTPUT when set.

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
dockerfile="$root/Dockerfile"

line=$(grep -E '^FROM ' "$dockerfile")
if [[ ! "$line" =~ ^FROM[[:space:]]+couchdb:([0-9]+\.[0-9]+\.[0-9]+)@(sha256:[0-9a-f]{64})[[:space:]]*$ ]]; then
  echo "Dockerfile FROM must be couchdb:<version>@sha256:<digest>, got: ${line}" >&2
  exit 1
fi
base="${BASH_REMATCH[1]}"
digest="${BASH_REMATCH[2]}"

if [ "${1:-}" = "--check" ]; then
  echo "Dockerfile pin OK: couchdb:${base}@${digest}"
  exit 0
fi

version="${1:-}"
version="${version#v}"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-r[0-9]+)?$ ]]; then
  echo "Version must look like 3.5.4 or 3.5.4-r2, got: ${version:-<empty>}" >&2
  exit 1
fi
expected="${version%%-r*}"
if [ "$base" != "$expected" ]; then
  echo "v${version} does not match Dockerfile base couchdb:${base}" >&2
  exit 1
fi

if ! git -C "$root" rev-parse -q --verify "refs/tags/v${version}" >/dev/null; then
  echo "git tag v${version} does not exist. Push the tag before publishing." >&2
  exit 1
fi

revision=$(git -C "$root" rev-parse HEAD)
tag_sha=$(git -C "$root" rev-parse "v${version}^{}")
if [ "$tag_sha" != "$revision" ]; then
  echo "v${version} points at ${tag_sha}, but HEAD is ${revision}" >&2
  exit 1
fi

created=$(git -C "$root" show -s --format=%cI HEAD)
source_date_epoch=$(git -C "$root" show -s --format=%ct HEAD)
repo="${GITHUB_REPOSITORY:-suzaku/couchdb-livesync}"
repo=$(printf '%s' "$repo" | tr '[:upper:]' '[:lower:]')
image="ghcr.io/${repo}"

version_key() {
  local v="${1#v}" rev=0
  if [[ "$v" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)(-r([0-9]+))?$ ]]; then
    rev="${BASH_REMATCH[5]:-0}"
    printf '%05d%05d%05d%05d' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "$rev"
  else
    return 1
  fi
}

current_key=$(version_key "$version")
newest=""
newest_key=""
previous=""
previous_key=""
while IFS= read -r t; do
  [ -n "$t" ] || continue
  k=$(version_key "$t") || continue
  if [ -z "$newest_key" ] || [[ "$k" > "$newest_key" ]]; then
    newest_key="$k"
    newest="${t#v}"
  fi
  if [[ "$k" < "$current_key" ]] && { [ -z "$previous_key" ] || [[ "$k" > "$previous_key" ]]; }; then
    previous_key="$k"
    previous="$t"
  fi
done < <(git -C "$root" tag -l 'v[0-9]*')

extra="sha-${revision}"
float=false
if [ "$version" = "$newest" ]; then
  minor="${base%.*}"
  major="${base%%.*}"
  extra="${minor},${major},latest,${extra}"
  float=true
fi

emit() {
  printf '%s=%s\n' "$1" "$2"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"
  fi
}

emit version "$version"
emit image "$image"
emit base "$base"
emit digest "$digest"
emit revision "$revision"
emit created "$created"
emit source_date_epoch "$source_date_epoch"
emit extra "$extra"
emit float "$float"
emit previous "$previous"
