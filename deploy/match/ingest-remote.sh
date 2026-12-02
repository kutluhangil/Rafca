#!/usr/bin/env bash
#
# Downloads & filters Open Library dumps on Mac (into /Volumes/ProjectClaude/.rafca-work
# so macmini-server's 128 GB SSD never holds raw dumps or intermediates), then streams
# books_index.tsv directly into the Postgres container on macmini-server.
#
# Usage (from Mac, repo root):
#   LANGUAGES=tur,eng MAX_PER_LANGUAGE=500000 ./deploy/match/ingest-remote.sh
#
# Environment:
#   WORK_DIR          local scratch dir on Mac (default /Volumes/ProjectClaude/.rafca-work)
#   DOCKER_CONTEXT    docker context name (default macmini)
#   PG_CONTAINER      postgres container name (default rafca-match-postgres-1)
#   PGUSER PGDATABASE database credentials matching deploy/match/.env (default rafca / rafca)
#   LANGUAGES         priority-ordered ISO 639-2 codes (default tur,eng)
#   MAX_PER_LANGUAGE  per-language row cap (default 500000)

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
service="$repo/services/index"

WORK_DIR="${WORK_DIR:-$repo/../.rafca-work}"
DOCKER_CONTEXT="${DOCKER_CONTEXT:-macmini}"
PG_CONTAINER="${PG_CONTAINER:-rafca-match-postgres-1}"
PGUSER="${PGUSER:-rafca}"
PGDATABASE="${PGDATABASE:-rafca}"
LANGUAGES="${LANGUAGES:-tur,eng}"
MAX_PER_LANGUAGE="${MAX_PER_LANGUAGE:-500000}"

mkdir -p "$WORK_DIR"

editions="$WORK_DIR/editions.txt.gz"
authors="$WORK_DIR/authors.txt.gz"
records="$WORK_DIR/records.jsonl"
author_keys="$WORK_DIR/author_keys.txt"
author_names="$WORK_DIR/author_names.tsv"
copy_file="$WORK_DIR/books_index.tsv"

echo "==> building ol-index (local Mac)"
(cd "$service" && go build -o "$WORK_DIR/ol-index" ./cmd/ol-index)

download() {
  local url="$1" target="$2"
  if [ -s "$target" ]; then
    echo "==> reusing $(basename "$target")"
    return
  fi
  echo "==> downloading $(basename "$target")"
  curl -sSL --retry 3 -C - "$url" -o "$target"
}

url_size() {
  curl -sIL "$1" | awk 'tolower($1)=="content-length:"{val=$2} END{gsub(/\r/,"",val); print val+0}'
}

resolve_dump_urls() {
  if [ -n "${DUMP_DATE:-}" ]; then
    EDITIONS_URL="https://archive.org/download/ol_dump_${DUMP_DATE}/ol_dump_editions_${DUMP_DATE}.txt.gz"
    AUTHORS_URL="https://archive.org/download/ol_dump_${DUMP_DATE}/ol_dump_authors_${DUMP_DATE}.txt.gz"
    return
  fi

  local min_bytes=5000000000
  local latest_url="https://openlibrary.org/data/ol_dump_editions_latest.txt.gz"
  local latest_size
  latest_size="$(url_size "$latest_url")"
  if [ "$latest_size" -ge "$min_bytes" ]; then
    EDITIONS_URL="$latest_url"
    AUTHORS_URL="https://openlibrary.org/data/ol_dump_authors_latest.txt.gz"
    return
  fi

  echo "==> latest dump too small or unavailable ($latest_size bytes); finding newest full archive.org dump..."
  local candidates
  candidates="$(curl -sL 'https://archive.org/advancedsearch.php?q=identifier:ol_dump_20*&fl[]=identifier&sort[]=identifier+desc&rows=6&output=json' \
    | python3 -c 'import sys,json; [print(d["identifier"].removeprefix("ol_dump_")) for d in json.load(sys.stdin)["response"]["docs"]]')"
  for d in $candidates; do
    local url="https://archive.org/download/ol_dump_${d}/ol_dump_editions_${d}.txt.gz"
    local sz
    sz="$(url_size "$url")"
    if [ "$sz" -ge "$min_bytes" ]; then
      echo "==> selected full dump date: $d ($sz bytes)"
      EDITIONS_URL="$url"
      AUTHORS_URL="https://archive.org/download/ol_dump_${d}/ol_dump_authors_${d}.txt.gz"
      return
    fi
  done
  echo "ingest: could not find a full (>=5GB) Open Library dump on archive.org" >&2
  exit 1
}

resolve_dump_urls
download "$EDITIONS_URL" "$editions"
download "$AUTHORS_URL" "$authors"

if [ -s "$records" ] && [ -s "$author_keys" ]; then
  echo "==> reusing $(basename "$records")"
else
  echo "==> filtering editions ($LANGUAGES, cap=$MAX_PER_LANGUAGE)"
  "$WORK_DIR/ol-index" filter \
    -in "$editions" -out "$records" -author-keys "$author_keys" \
    -languages "$LANGUAGES" -max-per-language "$MAX_PER_LANGUAGE"
fi

if [ -s "$author_names" ]; then
  echo "==> reusing $(basename "$author_names")"
else
  echo "==> resolving author names"
  "$WORK_DIR/ol-index" authors -in "$authors" -keys "$author_keys" -out "$author_names"
fi

if [ -s "$copy_file" ]; then
  echo "==> reusing $(basename "$copy_file")"
else
  echo "==> writing COPY TSV"
  "$WORK_DIR/ol-index" join -in "$records" -names "$author_names" -out "$copy_file"
fi

index_defs="$(grep -hE '^create index (books_trgm|books_fts) ' "$repo"/supabase/migrations/*_books_index.sql)"

echo "==> streaming $(wc -l < "$copy_file" | tr -d ' ') rows into $DOCKER_CONTEXT:$PG_CONTAINER"
docker --context "$DOCKER_CONTEXT" exec -i "$PG_CONTAINER" \
  psql -U "$PGUSER" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 <<'SQL'
drop table if exists public.books_index_staging;
create unlogged table public.books_index_staging (
  ol_key       text,
  isbn13       text,
  title        text,
  subtitle     text,
  authors      text[],
  publisher    text,
  publish_year int,
  language     text,
  cover_url    text
);
SQL

docker --context "$DOCKER_CONTEXT" exec -i "$PG_CONTAINER" \
  psql -U "$PGUSER" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 \
  -c "copy public.books_index_staging from stdin" < "$copy_file"

echo "==> upserting into public.books_index and rebuilding GIN indexes"
docker --context "$DOCKER_CONTEXT" exec -i "$PG_CONTAINER" \
  psql -U "$PGUSER" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 <<SQL
set maintenance_work_mem = '512MB';

drop index if exists public.books_trgm;
drop index if exists public.books_fts;

insert into public.books_index
       (ol_key, isbn13, title, subtitle, authors, publisher, publish_year, language, cover_url)
select distinct on (ol_key)
       ol_key, isbn13, title, subtitle, authors, publisher, publish_year, language, cover_url
  from public.books_index_staging
 where ol_key is not null
 order by ol_key
on conflict (ol_key) do update set
  isbn13       = excluded.isbn13,
  title        = excluded.title,
  subtitle     = excluded.subtitle,
  authors      = excluded.authors,
  publisher    = excluded.publisher,
  publish_year = excluded.publish_year,
  language     = excluded.language,
  cover_url    = excluded.cover_url;

$index_defs
analyze public.books_index;
drop table public.books_index_staging;
select 'loaded ' || count(*) || ' rows' from public.books_index;
SQL
