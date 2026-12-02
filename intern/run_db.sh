#!/bin/sh
docker rm -f db-thu 2>/dev/null || true
docker run -d \
  --name db-thu \
  --restart unless-stopped \
  -e POSTGRES_DB=shoplite \
  -e POSTGRES_USER=shoplite \
  -e POSTGRES_PASSWORD=thu123 \
  -p 5433:5432 \
  -v pgdata-thu:/var/lib/postgresql/data \
  postgres:16-alpine
