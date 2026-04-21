FROM crystallang/crystal:1.19 AS build

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get -qq update && \
  apt-get -y install --no-install-recommends \
    g++ \
    liblzma-dev \
    libsqlite3-dev && \
  rm -rf /var/lib/apt/lists/*

WORKDIR /amber-v2

COPY config config
COPY src src
COPY vendor vendor
COPY shard.lock shard.lock
COPY shard.yml shard.yml

RUN shards install --production
RUN CC=g++ shards build amber_v2 --release --static --no-debug


FROM debian:trixie-slim

WORKDIR /app

RUN apt-get -qq update && \
  apt-get -qy install --no-install-recommends \
    curl \
    libyaml-dev && \
  rm -rf /var/lib/apt/lists/*

COPY --from=build /amber-v2/bin/amber_v2 /app/bin/server
COPY config/environments/production.yml /app/config/environments/production.yml

ENV AMBER_ENV=production

HEALTHCHECK CMD curl --fail http://0.0.0.0:8080/json || exit 1

ENTRYPOINT ["/app/bin/server"]
