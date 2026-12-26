# Multi-arch release definition. CI publishes the `image` target.
# `docker buildx bake` builds the native `local` target and loads it.

variable "IMAGE" {
  default = "ghcr.io/suzaku/couchdb-livesync"
}

variable "VERSION" {
  default = "dev"
}

# Comma-separated tags without the registry, e.g. "3.5,3,latest,sha-abc".
variable "EXTRA_TAGS" {
  default = ""
}

variable "REVISION" {
  default = ""
}

variable "CREATED" {
  default = ""
}

variable "BASE_NAME" {
  default = ""
}

variable "BASE_DIGEST" {
  default = ""
}

function "csv" {
  params = [s]
  result = s == "" ? [] : split(",", s)
}

function "image_tags" {
  params = []
  result = concat(
    ["${IMAGE}:${VERSION}"],
    [for t in csv(EXTRA_TAGS) : "${IMAGE}:${t}"]
  )
}

function "labels" {
  params = []
  result = merge(
    {
      "org.opencontainers.image.title"       = "couchdb-livesync"
      "org.opencontainers.image.description" = "CouchDB with Obsidian LiveSync settings baked in"
      "org.opencontainers.image.source"      = "https://github.com/suzaku/couchdb-livesync"
      "org.opencontainers.image.url"         = "https://github.com/suzaku/couchdb-livesync"
      "org.opencontainers.image.version" = VERSION
    },
    REVISION == "" ? {} : {
      "org.opencontainers.image.revision" = REVISION
    },
    CREATED == "" ? {} : {
      "org.opencontainers.image.created" = CREATED
    },
    BASE_NAME == "" ? {} : {
      "org.opencontainers.image.base.name"   = BASE_NAME
      "org.opencontainers.image.base.digest" = BASE_DIGEST
    }
  )
}

target "image" {
  context    = "."
  dockerfile = "Dockerfile"
  platforms  = ["linux/amd64", "linux/arm64"]
  tags       = image_tags()
  labels     = labels()
}

target "local" {
  inherits = ["image"]
  # Native platform only, so the result can be loaded into the local engine.
  platforms = []
  tags      = ["couchdb-livesync:dev"]
  output    = ["type=docker"]
}

group "default" {
  targets = ["local"]
}
