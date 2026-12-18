<div align="center">

<img src="docs/media/hero.svg" alt="Rafça — a shelf photographed level, corners framed, OCR boxes on each spine and results sorted into matched, review and unknown" width="100%">

<p>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Riverpod%20%2B%20Drift-c9963f?style=for-the-badge&labelColor=12100e">
  <img alt="Go" src="https://img.shields.io/badge/Go-matchd%20service-f5bd62?style=for-the-badge&labelColor=12100e">
  <img alt="Open Library" src="https://img.shields.io/badge/catalogue-Open%20Library-7aa88a?style=for-the-badge&labelColor=12100e">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-c9963f?style=for-the-badge&labelColor=12100e">
</p>

<p><em>Photograph your shelf and the books land in your digital collection within seconds.<br>
No barcodes, no typing. Photos stay on your phone; only the recognised text goes to the server.</em></p>

<img src="docs/readme/pipeline.svg" alt="The Rafça pipeline: capture, warp, OCR, match, archive" width="100%">

</div>

<img src="docs/media/divider.svg" width="100%" alt="">

## What it is

Rafça is a local-first mobile app that recognises a physical bookshelf from one photo. Instead of scanning barcodes one by one, it finds dozens of spines side by side, corrects perspective, reads the spine text from four directions and matches each book against the Open Library catalogue.

<img src="docs/media/divider.svg" width="100%" alt="">

## How it works

| Step | |
|---|---|
| **1 · Capture** | A spirit level and shake guard: the shutter only releases when the phone is parallel to the shelf (±7°) and steady. |
| **2 · Frame and warp** | Drag four corners around the shelf; bilinear inverse mapping straightens the perspective. |
| **3 · Four-angle OCR** | ML Kit runs at 0°, 90°, 180° and 270°, so vertical and upside-down spine text is never missed. |
| **4 · Spine clustering** | A pure-Dart package splits text blocks into books by median spine width and Otsu thresholding. |
| **5 · Fuzzy match** | The Go `matchd` service matches titles and authors with PostgreSQL `pg_trgm` and `tsvector`. |
| **6 · Local archive** | Results are stored in a Drift SQLite database; the library opens instantly, even offline. |

Every match lands in one of three states: **MATCHED** (green, added directly), **REVIEW** (brass, pick the right edition or author) or **UNKNOWN** (red, search manually or ask a vision model with one tap).

<table>
  <tr>
    <td width="25%"><img src="stitch_spine_book_scanner_app/scan_camera/screen.png" alt="Camera with level guide"></td>
    <td width="25%"><img src="stitch_spine_book_scanner_app/scan_results/screen.png" alt="Scan results"></td>
    <td width="25%"><img src="stitch_spine_book_scanner_app/library_populated/screen.png" alt="The library"></td>
    <td width="25%"><img src="stitch_spine_book_scanner_app/shareable_shelf_card/screen.png" alt="Shareable shelf card"></td>
  </tr>
  <tr>
    <td align="center"><code>capture</code></td>
    <td align="center"><code>results</code></td>
    <td align="center"><code>library</code></td>
    <td align="center"><code>shelf card</code></td>
  </tr>
</table>

<img src="docs/media/divider.svg" width="100%" alt="">

## Design: Nocturnal Archivist

The interface borrows the calm of a quiet library at midnight: an obsidian-ink base (`#12100E`), warm brass accents like gold tooling on leather (`#C9963F`, `#F5BD62`), Literata for titles, Inter for the interface and IBM Plex Mono for ISBNs. Its signature component, `ShelfStrip`, turns the dominant colours of the spines into a horizontal colour band.

<img src="docs/media/divider.svg" width="100%" alt="">

## Beyond the scan

| Feature | Detail |
|---|---|
| **AR lens** | A live camera overlay that keeps an index of your library and marks spines you already own, throttled to one pass every 450 ms with frame skipping so the CPU stays low. |
| **Review queue** | Every REVIEW and UNKNOWN result waits in one place until you confirm an edition, an author or a manual search. |
| **Onboarding** | A 3-screen Nocturnal Archivist walkthrough on first launch explaining shelf scanning, on-device privacy, and collection tools. |
| **Archivist Wrapped** | A year-in-books summary with shareable cards. |
| **Shelf cards** | Share a shelf as an image. |
| **Local library & optional sync** | Drift on SQLite: opens instantly offline, with optional Supabase email-code cloud backup (`--dart-define=SUPABASE_URL=...`) that never uploads photos. |

<img src="docs/media/divider.svg" width="100%" alt="">

## Kept honest by CI

| Check | What it guards |
|---|---|
| **Dart packages** | The pure-Dart spine clustering package and its tests |
| **Go services** | `go vet` and unit tests for `services/match` and `services/index` |
| **Flutter app** | `flutter analyze` and the app's test suite |
| **Generated sources** | Drift and Riverpod generated code must be current before merge |
| **Performance budgets** | Budget evaluation tests, a synthetic pipeline benchmark, and a hard 15 MB cap on bundled fonts and design assets |
| **Database** | The Supabase schema, row-level security and pgTAP tests live with the code |

Before any feature work, a phase-0 accuracy spike ran the whole pipeline end to end on a labelled synthetic shelf set; the golden test keeps the result within ±3 % from then on. A signed release checklist closes every phase.

<img src="docs/media/divider.svg" width="100%" alt="">

## Türkçe özet

**Rafça**, kitaplığının tek bir fotoğrafından kitapları tanıyıp dijital koleksiyonuna ekleyen, yerel öncelikli bir mobil uygulama. Barkod okutmadan, tek tek yazmadan: raftaki sırtları bulup perspektifi düzeltiyor, sırt yazılarını dört yönden OCR ile okuyor ve Open Library kataloğuyla eşleştiriyor. Fotoğraflar telefondan çıkmıyor, sunucuya yalnızca okunan metin gidiyor. Kütüphane internet olmadan da açılıyor.

<img src="docs/media/divider.svg" width="100%" alt="">

## Development

```sh
cd app && flutter pub get
flutter analyze
flutter test
make test        # clustering package and spike evaluation
make eval        # phase-0 accuracy evaluation
```

```
app/                   Flutter client (iOS + Android): core, design, features
deploy/match/          Docker Compose, Cloudflare Tunnel, Open Library ingest scripts
deploy/site/           Static landing & privacy policy site (nginx + Cloudflare Tunnel)
packages/              spine_clustering, pure Dart
services/index         Open Library indexer (Go)
services/match         trigram + full-text matching service (Go)
supabase/              schema, RLS and pgTAP tests
spike/                 accuracy set and an Apple Vision CLI probe
```

## Durum

- Tanıtım & gizlilik sitesi (`docs/`): `https://rafca.kutluhangil.dev` ve `https://rafca.kutluhangil.dev/privacy/` (`macmini-server` + Cloudflare Tunnel `rafca-site`).
- Matching servisi (`matchd` + PostgreSQL 17 `pg_trgm`) ev sunucusu `macmini-server`'da Docker + Cloudflare Tunnel ile canlı: `https://rafca-match.kutluhangil.dev/v1/health`.

<div align="center">
<br>
<a href="https://github.com/kutluhangil"><img src="docs/media/signature.svg" width="100%" alt="Built by kutluhangil"></a>
<sub>MIT licensed · for readers whose shelves are bigger than their spreadsheets · titles in the banner are invented.</sub>
</div>
