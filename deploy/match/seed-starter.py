#!/usr/bin/env python3
"""
Fast Open Library starter seeder for macmini-server's books_index.

Pulls curated Turkish & English book sets from Open Library's public Search API
and bulk-upserts them into the remote Postgres container via stdin COPY so
`https://rafca-match.kutluhangil.dev/v1/match` answers Tier-1 local index hits
immediately while the full 13 GB bulk dump (`ingest-remote.sh`) is optional.
"""

from __future__ import annotations

import json
import subprocess
import sys
import urllib.parse
import urllib.request
from typing import Any

USER_AGENT = "Rafca/1.0 (https://github.com/kutluhangil/Rafca)"

QUERIES: list[tuple[str, str, int]] = [
    # Turkish literature & publishers (language=tur)
    ("language:tur", "tur", 100),
    ("language:tur publisher:iletisim", "tur", 100),
    ("language:tur publisher:yapi kredi", "tur", 100),
    ("language:tur publisher:can yayinlari", "tur", 100),
    ("language:tur publisher:is bankasi", "tur", 100),
    ("language:tur publisher:metis", "tur", 100),
    ("language:tur publisher:ithaki", "tur", 100),
    ("language:tur publisher:dergah", "tur", 80),
    ("language:tur publisher:dogan kitap", "tur", 80),
    ("language:tur publisher:sel yayincilik", "tur", 80),
    ("Orhan Pamuk", "tur", 40),
    ("Sabahattin Ali", "tur", 40),
    ("Oguz Atay", "tur", 30),
    ("Yasar Kemal", "tur", 40),
    ("Ahmet Hamdi Tanpinar", "tur", 30),
    ("Ihsan Oktay Anar", "tur", 30),
    ("Stefan Zweig language:tur", "tur", 40),
    ("Dostoyevski language:tur", "tur", 40),
    ("George Orwell language:tur", "tur", 40),
    # English popular fiction, sci-fi, classics, non-fiction
    ("subject:science_fiction language:eng", "eng", 100),
    ("subject:fantasy language:eng", "eng", 100),
    ("subject:classics language:eng", "eng", 100),
    ("subject:philosophy language:eng", "eng", 100),
    ("subject:history language:eng", "eng", 100),
    ("subject:computer_science language:eng", "eng", 100),
    ("subject:psychology language:eng", "eng", 80),
    ("Frank Herbert Dune", "eng", 20),
    ("George Orwell 1984", "eng", 20),
    ("Isaac Asimov Foundation", "eng", 30),
    ("Ursula K Le Guin", "eng", 30),
    ("Haruki Murakami", "eng", 30),
]


def fetch_docs(query: str, limit: int) -> list[dict[str, Any]]:
    params = urllib.parse.urlencode(
        {
            "q": query,
            "limit": str(limit),
            "fields": "key,title,subtitle,author_name,publisher,first_publish_year,language,isbn,cover_i",
        }
    )
    url = f"https://openlibrary.org/search.json?{params}"
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=15) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return data.get("docs", [])


def pick_isbn13(isbns: list[str] | None) -> str | None:
    if not isbns:
        return None
    for raw in isbns:
        clean = str(raw).strip().replace("-", "")
        if len(clean) == 13 and clean.isdigit() and (clean.startswith("978") or clean.startswith("979")):
            return clean
    return None


def pick_lang(langs: list[str] | None, fallback: str) -> str:
    if langs:
        if fallback in langs:
            return fallback
        return str(langs[0]).strip() or fallback
    return fallback


def pg_escape(value: str | None) -> str:
    if value is None or value == "":
        return r"\N"
    return (
        value.replace("\\", "\\\\")
        .replace("\t", " ")
        .replace("\n", " ")
        .replace("\r", " ")
    )


def pg_array(items: list[str]) -> str:
    escaped = []
    for item in items:
        clean = item.strip().replace("\t", " ").replace("\n", " ").replace("\r", " ")
        if not clean:
            continue
        clean = clean.replace("\\", "\\\\").replace('"', '\\"')
        escaped.append(f'"{clean}"')
    return "{" + ",".join(escaped) + "}"


def main() -> int:
    seen: dict[str, str] = {}
    for query, default_lang, limit in QUERIES:
        try:
            docs = fetch_docs(query, limit)
        except Exception as exc:
            print(f"warn: query {query!r} failed: {exc}", file=sys.stderr)
            continue

        for doc in docs:
            ol_key = str(doc.get("key") or "").strip()
            title = str(doc.get("title") or "").strip()
            if not ol_key or not title or ol_key in seen:
                continue

            subtitle = str(doc.get("subtitle") or "").strip() or None
            authors = [str(a) for a in (doc.get("author_name") or []) if str(a).strip()]
            publishers = doc.get("publisher") or []
            publisher = str(publishers[0]).strip() if publishers else None
            year = doc.get("first_publish_year")
            year_str = str(int(year)) if isinstance(year, int) and 1000 <= year <= 2100 else r"\N"
            lang = pick_lang(doc.get("language"), default_lang)
            isbn13 = pick_isbn13(doc.get("isbn"))
            cover_i = doc.get("cover_i")
            cover_url = (
                f"https://covers.openlibrary.org/b/id/{cover_i}-M.jpg"
                if isinstance(cover_i, int) and cover_i > 0
                else None
            )

            seen[ol_key] = "\t".join(
                [
                    pg_escape(ol_key),
                    pg_escape(isbn13),
                    pg_escape(title),
                    pg_escape(subtitle),
                    pg_escape(pg_array(authors)),
                    pg_escape(publisher),
                    year_str,
                    pg_escape(lang),
                    pg_escape(cover_url),
                ]
            )

    if not seen:
        print("error: no books fetched from Open Library", file=sys.stderr)
        return 1

    print(f"==> fetched {len(seen)} unique Open Library works; loading into macmini Postgres...")
    tsv_payload = "\n".join(seen.values()) + "\n"

    setup_sql = """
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
    """
    upsert_sql = """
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
    analyze public.books_index;
    drop table public.books_index_staging;
    select 'books_index total: ' || count(*) || ' rows (' ||
           count(*) filter (where language = 'tur') || ' tur, ' ||
           count(*) filter (where language = 'eng') || ' eng)'
      from public.books_index;
    """

    base_cmd = [
        "docker",
        "--context",
        "macmini",
        "exec",
        "-i",
        "rafca-match-postgres-1",
        "psql",
        "-U",
        "rafca",
        "-d",
        "rafca",
        "-X",
        "-q",
        "-v",
        "ON_ERROR_STOP=1",
    ]
    subprocess.run(base_cmd, input=setup_sql.encode("utf-8"), check=True)
    subprocess.run(
        base_cmd + ["-c", "copy public.books_index_staging from stdin"],
        input=tsv_payload.encode("utf-8"),
        check=True,
    )
    res = subprocess.run(
        base_cmd + ["-t", "-A"],
        input=upsert_sql.encode("utf-8"),
        capture_output=True,
        check=True,
    )
    print(res.stdout.decode("utf-8").strip())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
