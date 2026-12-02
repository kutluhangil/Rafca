#!/usr/bin/env bash
#
# Runs directly on macmini-server inside /srv/data/apps/rafca-openlibrary (1 TB disk).
# Downloads the Open Library bulk dumps (~13.4 GB), extracts tur + eng editions via
# the amd64 `ol-index` binary, and bulk-loads them into the `rafca-match-postgres-1`
# Docker container's `public.books_index` table.

set -euo pipefail

WORK_DIR="${WORK_DIR:-/srv/data/apps/rafca-openlibrary}"
PG_CONTAINER="${PG_CONTAINER:-rafca-match-postgres-1}"
PGUSER="${PGUSER:-rafca}"
PGDATABASE="${PGDATABASE:-rafca}"
LANGUAGES="${LANGUAGES:-tur,eng}"
MAX_PER_LANGUAGE="${MAX_PER_LANGUAGE:-1500000}"

mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

editions="$WORK_DIR/editions.txt.gz"
authors="$WORK_DIR/authors.txt.gz"
records="$WORK_DIR/records.jsonl"
author_keys="$WORK_DIR/author_keys.txt"
author_names="$WORK_DIR/author_names.tsv"
copy_file="$WORK_DIR/books_index.tsv"

url_size() {
  curl -sIL "$1" | awk 'tolower($1)=="content-length:"{val=$2} END{gsub(/\r/,"",val); print val+0}'
}

resolve_dump_urls() {
  if [ -n "${DUMP_DATE:-}" ]; then
    EDITIONS_URL="https://archive.org/download/ol_dump_${DUMP_DATE}/ol_dump_editions_${DUMP_DATE}.txt.gz"
    AUTHORS_URL="https://archive.org/download/ol_dump_${DUMP_DATE}/ol_dump_authors_${DUMP_DATE}.txt.gz"
    return
  fi

  # A complete editions dump is > 5 GB; smaller files indicate a partial/corrupted upload.
  local min_bytes=5000000000
  local latest_url="https://openlibrary.org/data/ol_dump_editions_latest.txt.gz"
  local latest_size
  latest_size="$(url_size "$latest_url")"
  if [ "$latest_size" -ge "$min_bytes" ]; then
    EDITIONS_URL="$latest_url"
    AUTHORS_URL="https://openlibrary.org/data/ol_dump_authors_latest.txt.gz"
    return
  fi

  echo "[$(date -Iseconds)] latest dump too small or unavailable ($latest_size bytes); resolving full archive.org dump..."
  local candidates
  candidates="$(curl -sL 'https://archive.org/advancedsearch.php?q=identifier:ol_dump_20*&fl[]=identifier&sort[]=identifier+desc&rows=6&output=json' \
    | python3 -c 'import sys,json; [print(d["identifier"].removeprefix("ol_dump_")) for d in json.load(sys.stdin)["response"]["docs"]]')"
  for d in $candidates; do
    local url="https://archive.org/download/ol_dump_${d}/ol_dump_editions_${d}.txt.gz"
    local sz
    sz="$(url_size "$url")"
    if [ "$sz" -ge "$min_bytes" ]; then
      echo "[$(date -Iseconds)] selected full dump date: $d ($sz bytes)"
      EDITIONS_URL="$url"
      AUTHORS_URL="https://archive.org/download/ol_dump_${d}/ol_dump_authors_${d}.txt.gz"
      return
    fi
  done
  echo "ingest: could not find a full (>=5GB) Open Library dump on archive.org" >&2
  exit 1
}

download() {
  local url="$1" target="$2"
  local expected
  expected="$(curl -sIL "$url" | awk 'tolower($1)=="content-length:"{val=$2} END{gsub(/\r/,"",val); print val}')"
  if [ -s "$target" ] && [ -n "$expected" ]; then
    local actual
    actual="$(stat -c '%s' "$target")"
    if [ "$actual" = "$expected" ]; then
      echo "[$(date -Iseconds)] reusing complete $(basename "$target") ($actual bytes)"
      return
    fi
  fi
  echo "[$(date -Iseconds)] downloading $(basename "$target") from $url"
  curl -fSL --retry 5 --retry-delay 5 -C - "$url" -o "$target"
  echo "[$(date -Iseconds)] finished $(basename "$target") ($(stat -c '%s' "$target") bytes)"
}

resolve_dump_urls
source_stamp="$WORK_DIR/.source_editions_url"
if [ ! -f "$source_stamp" ] || [ "$(cat "$source_stamp")" != "$EDITIONS_URL" ]; then
  echo "[$(date -Iseconds)] source dump changed; clearing stale dump/intermediate files"
  rm -f "$authors" "$editions" "$records" "$author_keys" "$author_names" "$copy_file"
  printf '%s\n' "$EDITIONS_URL" > "$source_stamp"
fi
download "$AUTHORS_URL" "$authors"
download "$EDITIONS_URL" "$editions"

if [ -s "$records" ] && [ -s "$author_keys" ]; then
  echo "[$(date -Iseconds)] reusing $(basename "$records")"
else
  echo "[$(date -Iseconds)] pass 1/3: filtering editions ($LANGUAGES, cap=$MAX_PER_LANGUAGE)"
  "$WORK_DIR/ol-index" filter \
    -in "$editions" -out "$records" -author-keys "$author_keys" \
    -languages "$LANGUAGES" -max-per-language "$MAX_PER_LANGUAGE"
fi

if [ -s "$author_names" ]; then
  echo "[$(date -Iseconds)] reusing $(basename "$author_names")"
else
  echo "[$(date -Iseconds)] pass 2/3: resolving author names"
  "$WORK_DIR/ol-index" authors -in "$authors" -keys "$author_keys" -out "$author_names"
fi

if [ -s "$copy_file" ]; then
  echo "[$(date -Iseconds)] reusing $(basename "$copy_file")"
else
  echo "[$(date -Iseconds)] pass 3/3: writing COPY TSV"
  "$WORK_DIR/ol-index" join -in "$records" -names "$author_names" -out "$copy_file"
fi

row_count="$(wc -l < "$copy_file" | tr -d ' ')"
echo "[$(date -Iseconds)] loading $row_count rows into $PG_CONTAINER..."

docker exec -i "$PG_CONTAINER" \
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

docker exec -i "$PG_CONTAINER" \
  psql -U "$PGUSER" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 \
  -c "copy public.books_index_staging from stdin" < "$copy_file"

echo "[$(date -Iseconds)] upserting into public.books_index and rebuilding GIN indexes..."
docker exec -i "$PG_CONTAINER" \
  psql -U "$PGUSER" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 <<'SQL'
set maintenance_work_mem = '1GB';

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
  isbn13       = coalesce(excluded.isbn13, public.books_index.isbn13),
  title        = excluded.title,
  subtitle     = coalesce(excluded.subtitle, public.books_index.subtitle),
  authors      = case when cardinality(excluded.authors) > 0 then excluded.authors else public.books_index.authors end,
  publisher    = coalesce(excluded.publisher, public.books_index.publisher),
  publish_year = coalesce(excluded.publish_year, public.books_index.publish_year),
  language     = coalesce(excluded.language, public.books_index.language),
  cover_url    = coalesce(excluded.cover_url, public.books_index.cover_url);

create index books_trgm on public.books_index using gin (search_blob extensions.gin_trgm_ops);
create index books_fts  on public.books_index using gin (search_tsv);
analyze public.books_index;
drop table public.books_index_staging;
select 'DONE: loaded ' || count(*) || ' total rows (' ||
       count(*) filter (where language = 'tur') || ' tur, ' ||
       count(*) filter (where language = 'eng') || ' eng)'
  from public.books_index;
SQL

echo "[$(date -Iseconds)] ALL DONE"
