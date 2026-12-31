# Rafça — faz ilerlemesi

Kaynak plan: `SPINE_BLUEPRINT.md`. Her fazın sonunda kabul kriterleri burada
işaretlenir.

## 31 Aralık 2026 — Vizör: uygulama arayüzü baştan tasarlandı

- [x] Ana ekran: tam ekran raf, sürüklenen "Kitaplık" sayfası ve deklanşör (`HomeScreen`, `LibraryScreen`, `ShelfScene`). Raf seçimi başlık menüsünde, sıralama/barkod/paylaşım "Diğer" menüsünde.
- [x] Kitap detayı: bulanık raf önünde dönen 3B kitap ve cam panel. Raf, baskı, ödünç kaydı, sırt fotoğrafı, düzenleme ve kaldırma "Kitap bilgileri" sayfasında.
- [x] Kapaklara göz atma (`/browse`) ve tarama paneli (`ScanPanel`). Bütün sırtlar eşleştiyse tek dokunuşla eklenir, değilse inceleme ekranı açılır.
- [x] İlk açılış turu: 10 kurgusal kitap, Gemini kapakları, bellekteki `DemoLibraryRepository`. Ayarlar'dan yeniden izlenir; testler gerçek veritabanına yazılmadığını doğrular.
- [x] Kaldırılanlar: `OnboardingScreen`, `BookCard`, ana ekrandaki sekme çubuğu ve tema düğmesi (tema Ayarlar'da), kullanılmayan 40+ metin.
- [x] Doğrulama: `flutter analyze` hatasız, `flutter test` yeşil, Chrome'da TR/açık ve EN/koyu tur baştan sona gezildi.
- [ ] Gerçek telefonda deneme: raf kaydırma ve bulanıklık performansı, kamera ile tarama paneli.
- [ ] Mağaza ekran görüntüleri ve tanıtım sitesi hâlâ eski arayüzü gösteriyor.

## 31 Aralık 2026 — Canlı Landing Page (`https://rafca.kutluhangil.dev`)

- [x] `site/` dizininde Vite + React 19 + TypeScript + Tailwind CSS v4 + shadcn (`/src/components/ui`) tabanlı canlı, animasyonlu landing page oluşturuldu.
- [x] 21st.dev `WordPopCaptions` (`site/src/components/ui/mg-cap-word-pop.tsx`, `zod` şemalı + Framer Motion spring kelime vurgulu), Family tarzı yükseklik morflayan adım çekmecesi (`family-tray.tsx`), 4 sekmeli canlı etkileşimli iPhone 16 Pro Liquid Glass simülatörü (`iphone-showcase.tsx`), 16 kitaplı etkileşimli Raf Şeridi oyun alanı (`shelf-playground.tsx`) ve TR/EN dil geçişi eklendi.
- [x] `docs/privacy/index.html` yeni Apple iOS 26 açık tasarım diline uyarlandı; `deploy/site/Dockerfile` çok aşamalı `node:22-alpine` → `nginx-unprivileged:1.30.1-alpine` akışına geçirildi ve `macmini-server` üzerinde `https://rafca.kutluhangil.dev` + `/privacy/` + `/health` canlı doğrulandı.

## 31 Aralık 2026 — Apple iOS 26 Liquid Glass Tasarım Yenilemesi (V3)

- [x] Onaylanan Google Stitch V3 (`docs/design-v3-apple/`) Apple iOS 26 Liquid Glass dili tüm Flutter uygulamasına uygulandı: açık iOS sistem gruplu zemin (`#F2F2F7`) + opak beyaz içerik kartları (`#FFFFFF`), koyu Apple karşılığı (`#000000` / `#1C1C1E` / `#2C2C2E`), etkileşimli öğelerde tek Apple Blue (`#0088FF` / `#0091FF`), SF benzeri `Inter` tipografi (`cv05`/`cv11`, sıkı başlık aralığı) ve `NoSplash` + anlık dokunma ölçekleme (`ApplePressScale`).
- [x] Yeni `LiquidGlassSurface`, `LiquidGlassIconButton` ve `ApplePressScale` bileşenleri (`app/lib/design/components/liquid_glass.dart`) ile yüzen iOS 26 alt navigasyon kapsülü + ayrık kamera eylem düğmesi (`HomeScreen`), `BookCard`, `PrimaryButton`, `ShelfStrip`, `ConfidenceBadge` güncellendi.
- [x] `OnboardingScreen`, `LibraryScreen` (beyaz kart içi Raf Şeridi + hap arama + Apple filtre hapları), `ShelvesScreen`/`ShelfCard`, `CameraScreen` + `ShutterButton`/`LevelIndicator`/`ArOverlayWidget` (iPhone kamera deklanşörü, `clearOverMedia` Liquid Glass kontrolleri ve buzlu cam AR etiketleri), `ScanResultsScreen`, `BookDetailScreen` ve `SettingsScreen` yenilendi.
- [x] Doğrulama: `flutter analyze` 0 hata/uyarı, `flutter test` 195/195 yeşil (`theme_test.dart` yeni tokenlara güncellendi), `scripts/check_performance_budgets.sh` geçti, imzalı `arm64-v8a` release APK derlenip `emulator-5556` üzerinde canlı doğrulandı.

## 30 Aralık 2026 — Yayın öncesi Faz 4 (İmzalama, Yayın Paketleri & Canlı Gizlilik)

- [x] Tanıtım sitesi ve gizlilik politikası `destek@kutluhangil.dev` + 30 Aralık 2026 güncellemesiyle `https://rafca.kutluhangil.dev` ve `/privacy/` adresinde canlıya alındı (`macmini-server` + Cloudflare Tunnel).
- [x] `/Users/kutluhangil/Downloads/Mobile Applications/Rafca/` klasörü (`BILMEN GEREKENLER.md`, `Anahtarlar/`, `Gorseller/`, `Magaza metinleri/`) oluşturuldu.
- [x] Android upload keystore (`rafca-upload-keystore.jks`) ve `key.properties` üretilip `chmod 700/600` ile `Mobile Applications/Rafca/Anahtarlar/` ve `macmini-server:/srv/data/backups/rafca/`'ya (SHA-256 doğrulamalı) yedeklendi.
- [x] Gradle `9.3.1`, AGP `9.1.1` ve Kotlin `2.4.10` güncellendi; imzalı `app-release.aab` (91.0 MB) ve split APK'lar (`arm64-v8a`: **44.21 MB** < 45 MB bütçe, `armeabi-v7a`: 36.6 MB) derlenip `scripts/check_performance_budgets.sh` geçirildi.
- [x] iOS `DEVELOPMENT_TEAM = 524A9HK5YP` ayarlandı; imzalı `Runner.xcarchive` ve App Store `.ipa` (`app/build/ios/ipa/`, 52.1 MB) hatasız oluşturuldu.

## 30 Aralık 2026 — Yayın öncesi Faz 3 (Tasarım, Erişilebilirlik, iOS/Android & Mağaza Görselleri)

- [x] `AdaptiveScaffold`: iOS/Cupertino dalına `Material` sarmalayıcısı (`leading`, `actions`, `body`), `largeTitle: false` desteği ve sınırlı yükseklik (`scrollable: false`) modu eklendi; `CropScreen` ve `ProcessingScreen`'deki sınırsız `RenderFlex` çökme riski giderildi.
- [x] `HomeScreen`, `ShelvesScreen`, `LibraryScreen`, `BookDetailScreen`, `SettingsScreen`: çift `AppBar` ve çift raf başlığı kaldırıldı; dar 360px ekranlardaki yatay taşmalar (`LibraryScreen` başlığı, `BookDetailScreen` ödünç kartı, `ScanResultsScreen` kaynak görsel başlığı, `CameraScreen` mod seçici) düzeltildi; `BookDetailScreen` sayfa kenar boşluğu ve tema uyumlu kapak yer tutucusu eklendi.
- [x] Erişilebilirlik ve kontrast: tüm ikon düğmelerine `tooltip`, `ShutterButton` / `HomeScreen` tarama düğmesi / filtre & mod haplarına `Semantics`, `LevelIndicator` & `ProcessingScreen`'e `liveRegion`, `WrappedCard` / `ShareCard`'a `MediaQuery.withNoTextScaling` eklendi; karanlık/aydınlık `SnackBar`, `_FormatChip`, `ArOverlayWidget` ve ikincil metin kontrastları WCAG AA uyumlu hâle getirildi; `PendingReviewsBanner`, `LevelIndicator` ve `ArOverlayWidget` yerelleştirildi; `SpineOverlay` animasyon süresi 400ms tavanına sabitlendi.
- [x] Mağaza görselleri (`scripts/generate_store_screenshots.py`): Türkçe başlıklardaki kenar kırpılmaları ve İngilizce görsellerdeki çevrilmemiş Türkçe metinler giderildi; tüm Android (`1080x2400`), iOS (`1290x2796`) ve Play Feature Graphic (`1024x500`) görselleri yeniden üretilip `Mobile Applications/Rafca/` klasörüyle eşitlendi.
- [x] Doğrulama: 196/196 Flutter testi yeşil (3 yeni Faz 3 regresyon testi eklendi), `flutter analyze` 0 hata / 0 uyarı, `scripts/check_performance_budgets.sh` geçti.

## 18 Aralık 2026 — Yayın öncesi Faz 1

- [x] Kuyruğa yeniden eklenen kayda yeni kimlik verilir. Eş zamanlı gönderimler aynı işlemi bekler.
- [x] Ayarlar üzerinden sürümlü JSON yedekleme ve geri yükleme eklendi. Kitaplar, bağlı katalog bilgileri, boş raflar, taramalar ve ödünç geçmişi aktarılır. Eski düz liste dosyaları, görseller, yerel yollar ve ayarlar kapsam dışı. İçe aktarma sınırı 32 MiB.
- [x] Bulut kayıtları e-posta koduyla doğrulanan hesaptan geri alınabilir. Yalnızca sunucuya gönderilen alanlar döner. Yerel katalog kimliği yerine başlık ve yazar kullanılır. Eski anonim oturum kaybedilmeden önce e-posta bağlanmalıdır.
- [x] Her iki yöntem boş kütüphane ve boş kuyruk gerektirir. JSON için eşitleme kapalı olmalıdır. Hatalı yüklemeler tek işlemde geri alınır.
- [x] Android yayın derlemesinde debug imzasına geçiş kaldırıldı.
- [x] Flutter analizi, 193 Flutter testi, performans kontrolü ve Android debug APK derlemesi geçti. Boyut denetimi önceki release APK’sını kullandı.
- [ ] Canlı Supabase e-posta, hesap kurtarma ve ikinci cihaz testi ile mağaza işleri YAPILACAKLAR.md içinde.

## Kararlar

| Konu | Karar | Tarih |
|------|-------|-------|
| Ürün adı | Rafça (kod adı SPINE, UI'da kullanılmaz) | 2026-08-26 |
| Platform | Flutter tek kod tabanı; önce Android'de doğrulanır, sonra iOS | 2026-08-26 |
| Package id | `com.kutluhangil.rafca` | 2026-08-26 |
| Tasarım token otoritesi | `stitch_spine_book_scanner_app/nocturnal_archivist/DESIGN.md` (blueprint §4.1 değil) | 2026-08-26 |
| Arayüz dili | Cihaz dili takip edilir, fallback TR | 2026-08-26 |
| Backend | Önce yerel Docker (Supabase CLI + compose), sonra bulut | 2026-08-26 |
| Doğrulama sırası | Faz içi doğrulama Chrome'da (`flutter run -d chrome`); emülatör ve cihaz tüm fazlar bitince | 2026-08-27 |
| Commit / push | Faz aralarında yapılır (önceki kural iptal) | 2026-08-27 |
| Pirinç rengi | `SpineSemanticColors.brass` semantik token — iki tema ramp'ın zıt uçlarından alır | 2026-08-27 |

| Yerel doğrulama veritabanı | Düz PostgreSQL 17 + pgTAP (Docker diski dolu); `supabase start` kanonik yol olarak kalır | 2026-08-27 |

Faz detayları: [PROGRESS_FAZ1.md](PROGRESS_FAZ1.md) · [PROGRESS_FAZ2.md](PROGRESS_FAZ2.md) · [PROGRESS_FAZ3.md](PROGRESS_FAZ3.md) · [PROGRESS_FAZ6.md](PROGRESS_FAZ6.md) · [PROGRESS_FAZ7.md](PROGRESS_FAZ7.md) · [PROGRESS_FAZ8.md](PROGRESS_FAZ8.md) · [PROGRESS_FAZ9.md](PROGRESS_FAZ9.md) · [PROGRESS_FAZ10.md](PROGRESS_FAZ10.md) · [PROGRESS_FAZ11.md](PROGRESS_FAZ11.md) · [PROGRESS_FAZ12.md](PROGRESS_FAZ12.md) · [PROGRESS_FAZ13.md](PROGRESS_FAZ13.md) · [PROGRESS_FAZ14.md](PROGRESS_FAZ14.md).

## 2026-12-02 — Canlı Site, Onboarding, Supabase Bulut Senkronu, Android/iOS Derleme ve 13 GB Katalog Yüklemesi

**Durum: KAPALI (sunucuda tam 13 GB Open Library dump indirmesi arka planda sürüyor; 672.567 satırlık indeks zaten canlı).**

- **Canlı Site & Gizlilik Politikası:** `deploy/site/` (`nginx-unprivileged` + Cloudflare Tunnel `rafca-site`) ile `https://rafca.kutluhangil.dev` ve `https://rafca.kutluhangil.dev/privacy/` canlıya alındı; `docs/` ve `WrappedCard` içindeki tüm eski `rafca.app` bağlantıları güncellendi.
- **Open Library Tam Katalog (1 TB Disk):** `deploy/match/ingest-on-server.sh` (eksik `< 5 GB` dump koruması ve kaynak değişimi temizliğiyle) `macmini-server` üzerindeki 1 TB `/srv/data/apps/rafca-openlibrary/` diskinde başlatıldı (`ol_dump_2026-10-31`, 12.63 GB editions + 747 MB authors). Bu arada ilk çalışma zaten 672.567 kayıt (`5.464 tur`, `667.087 eng`) yükledi.
- **3 Ekranlı Onboarding:** Nocturnal Archivist dilinde `OnboardingScreen` (`lib/features/onboarding/`), `OnboardingController` (`SharedPreferences`) ve `GoRouter` ilk açılış yönlendirmesi eklendi + widget testleri yazıldı.
- **Supabase Bulut Senkronu & Migration:** `supabase/migrations/20261202090000_book_loans_and_shelf_position.sql` (PostgreSQL üzerinde doğrulandı) ve `rls_test.sql` (21 test) güncellendi; `supabase_flutter ^2.18.3` ile `CloudSyncService` (RFC 4122 UUIDv5 deterministik eşleme, anonim giriş, `SyncQueueDao` drainer, `capture_path` dışlama) ve `SettingsScreen` dürüst yapılandırma/manuel senkron arayüzü eklendi.
- **Android Release & iOS Derleme:** `app/android/app/build.gradle.kts` `key.properties` imza desteği + `proguard-rules.pro` (R8 ML Kit non-Latin kuralı) eklendi ve `flutter build apk --release --split-per-abi` + `scripts/check_performance_budgets.sh` (< 45 MB bütçe) doğrulandı. `sentry_flutter ^10.7.0` güncellemesiyle Xcode 27 Swift uyumsuzluğu giderildi ve `pod install` + `flutter build ios --simulator --no-codesign` (`Runner.app`) başarıyla derlendi.
- **Doğrulama:** `flutter analyze --fatal-infos` 0 sorun, `flutter test` 192/192 yeşil, `spine_clustering` 25/25, `spike` 28/28, `services/match` 25/25, `services/index` 11/11.

## 2026-12-01 — Sertleştirme, Hata Kapatma ve Canlı `matchd` Entegrasyonu

**Durum: KAPALI.**

- **CI & Codegen:** `flutter_riverpod` 3.5 / `riverpod_generator` 4.0.10 / `drift` 2.35 / `drift_dev` 2.35.3 / `build_runner` 2.17.1 (`analyzer` 14.7) geçişiyle 6 saatlik CI `build_runner` kilitlenmesi çözüldü; `.github/workflows/ci.yml`'e Go servisleri (`services/match`, `services/index`) ve `timeout-minutes` eklendi.
- **Uygulama Bug'ları & Kalıcılık:** `shared_preferences` ile tema, dil ve bulut senkron anahtarı kalıcı hale getirildi (`app_preferences.dart`); katalog bağlı kitap düzenleme önceliği (`manualTitle`/`manualAuthor`), `authorAsc`/`titleAsc` sıralaması, `getAllBooks` aktif ödünç join'i, `PendingReviewsBanner` düzeltme akışı ve boş ekran `Spacer` taşması düzeltildi; `Design Gallery` butonu `kDebugMode` arkasına alındı.
- **Canlı AR, i18n ve Manifestler:** `CameraScreen` `startImageStream` -> `ArLensController.processRawFrame` -> `OcrEngine.recognizeRawFrame` (NV21/BGRA8888, 450ms throttle) bağlandı; kalan sabit kullanıcı metinleri TR/EN ARB'lere alındı; Android `INTERNET` izni + `Rafça` etiketi, iOS `Info.plist` (`NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `ITSAppUsesNonExemptEncryption=false`, `Rafça`) ve `Podfile`/Xcode deployment target `15.5` güncellendi.
- **Backend & Uçtan Uca Eşleştirme:** `matchd` `pgxpool` `search_path` (tüm bağlantılar) + `-healthcheck` bayrağı + Open Library Search fallback zinciri eklendi; `services/match/Dockerfile`, `deploy/match/` (`compose.yaml`, `Dockerfile.postgres`, `ingest-remote.sh`, `seed-starter.py`) oluşturuldu ve `macmini-server`'da Cloudflare Tunnel ile `https://rafca-match.kutluhangil.dev` adresinde canlıya alındı. Flutter `MatchApiClient` (`/v1/match`, `/v1/enhance`, uzak katalog araması) `ProcessingScreen`, `ReviewBottomSheet` ve `ManualSearchScreen`'e bağlandı.

## FAZ 14 — AR Canlı Raf Lensi & Kitapçı Keşif Modu (Live AR HUD)

**Durum: KAPALI.**

`ArMatchingEngine` bellek içi mikrosaniye seviyesinde trigram eşleme motoru (okundu/okunacak/yok ayrımı),
`ArLensController` 450ms throttling ve kare atlama koruması ile tepe CPU <%15 ve pil tasarruflu akış işleyicisi,
`ArOverlayWidget` ve `_ArHudPainter` ile Nocturnal Archivist temalı canlı sınırlayıcı kutular ve durum rozetleri,
Kütüphanede olmayan kitaplar için tek tıkla istek listesine ekleme (`_onTapArItem`),
`CameraScreen` üzerinde "RAF SIRTI" / "BARKOD (ISBN)" / "CANLI AR" üçlü mod seçici geçişi ve TR/EN ARB yerelleştirmeleri tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 167/167 yeşil (%100 başarı).
Detay: [PROGRESS_FAZ14.md](PROGRESS_FAZ14.md).

## FAZ 13 — Yıpranmış Sırtlar İçin Barkod Fallback (ISBN Scanner)

**Durum: KAPALI.**

`IsbnValidator` ile ISBN-10 (mod 11) & ISBN-13 (mod 10) temizleme, doğrulama, formatlama ve dönüşüm motoru,
`BarcodeEngine` ile koşullu native/stub `google_mlkit_barcode_scanning` EAN-13/EAN-8 okuyucu altyapısı,
`BarcodeLookupService` ile 3 kademeli yerel öncelikli çözümleme (Drift SQLite `CatalogBooks` -> Open Library `jscmd=data` -> Google Books API -> yerel önbelleğe alma),
`ManualSearchScreen` arama alanında barkod butonu ve otomatik ISBN algılama,
`CameraScreen` üzerinde "RAF SIRTI" / "BARKOD (ISBN)" mod geçişi, özel 270x150 kadraj rehberi ve bulunan kitap detay alt sayfası (`_showBarcodeBookSheet`),
`LibraryRepository.addBook` tekil kitap ekleme metodu ve TR/EN ARB yerelleştirmeleri tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 155/155 yeşil (%100 başarı).
Detay: [PROGRESS_FAZ13.md](PROGRESS_FAZ13.md).

## FAZ 12 — Archivist Wrapped (Kütüphane Özeti & İnfografik Paylaşım Kartları)

**Durum: KAPALI.**

Kütüphane analitik motoru (`CollectionAnalyticsService`), 6 renk ailesi HSL/HSV spektrum analitiği,
fiziksel raf metre hesabı (2.8 cm katsayısı), baş yazar/yayınevi ve en eski eser tespiti, okuma durumu rasyoları,
çift formatlı infografik kart (`WrappedCard`: 9:16 Story & 1:1 Square) ve `ArchivistWrappedBottomSheet`,
`LibraryScreen` ve `SettingsScreen` giriş noktaları, TR/EN ARB yerelleştirme ve `ShareService` görsel/metin paylaşımı tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 141/141 yeşil.
Detay: [PROGRESS_FAZ12.md](PROGRESS_FAZ12.md).

## FAZ 11 — Fiziksel-Dijital İkiz ve Ödünç Takipçisi

**Durum: KAPALI.**

Fiziksel raf konumu (`UserBooks.shelfPosition`, 1-based sol-sağ sırası) ve dijital ikiz sıralaması (`BookSortOption.shelfPositionAsc`),
Ödünç takipçisi (`BookLoans` Drift SQLite tablosu, v2->v3 migration), ödünç verme ve iade alma işlemleri (`loanBook`, `returnBook`),
Kütüphane ekranında "Ödünçtekiler" filtresi ve sıralama menüsü, kitap detayında ödünç kartı (`_buildLoanCard`) ve raf rozeti,
TR/EN ARB yerelleştirme ve `uppercaseForLocale` entegrasyonu tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 134/134 yeşil.
Detay: [PROGRESS_FAZ11.md](PROGRESS_FAZ11.md).

## FAZ 10 — Sertleştirme ve Mağaza (A9)

**Durum: KAPALI.**

Performans bütçeleri (`PerformanceBudgets`: cold start < 2s, scan pipeline < 8s, APK < 45MB, RAM < 250MB) ve CI doğrulama betiği (`scripts/check_performance_budgets.sh`),
çevrimdışı hata kuyruğu ve telemetri servisi (`OfflineErrorQueue`, `AppTelemetryService`, Sentry uyumluluğu, global error hooks),
gizlilik ve güvenlik formları (`/docs/privacy/`: `PRIVACY_POLICY.md`, `APP_STORE_NUTRITION_LABEL.md`, `PLAY_DATA_SAFETY.md`),
mağaza metaverileri ve test planları (`/docs/store/`: `STORE_LISTINGS_TR.md`, `_EN.md`, `PLAY_CLOSED_TEST_PLAN.md`, `APP_STORE_CONNECT.md`, `SCREENSHOTS_SPEC.md`),
vektörel uygulama ikonları (`app/assets/icons/app_icon*.svg`) ve kabul kontrol listesi (`/docs/RELEASE_CHECKLIST.md`) tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 124/124 yeşil.
Detay: [PROGRESS_FAZ10.md](PROGRESS_FAZ10.md).

## FAZ 9 — Paylaşım ve Yerelleştirme (A9)

**Durum: KAPALI.**

Paylaşılabilir koleksiyon kartı (Image 13 - `ShareCard`, `ShareBottomSheet`, `share_plus` PNG/metin dışa aktarma),
TR/EN i18n altyapısı (`flutter_localizations`, ARB dosyaları, `LocaleController`, tüm ekranların yerelleştirilmesi),
Ayarlar ekranı (`SettingsScreen` - tema modu, dil seçici, bulut senkronu anahtarı, RFC 4180 CSV & JSON veri dışa aktarımı,
kütüphaneyi sıfırlama ve gizlilik bildirimi) tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 118/118 yeşil.
Detay: [PROGRESS_FAZ9.md](PROGRESS_FAZ9.md).

## FAZ 8 — Kütüphane ve Raflar (A8)

**Durum: KAPALI.**

Kütüphane ana ekranı (`LibraryScreen`), boş/dolu durumlar, dinamik `ShelfStrip`,
inceleme bekleyenler şeridi (`PendingReviewsBanner`), okuma durumu filtreleri, anlık arama,
kitap detay ekranı (`BookDetailScreen` - "Proof of Capture" yerel sırt kırpımı ve üstveri düzenleme),
raflar yönetim ekranı (`ShelvesScreen` - `ShelfCard`, mini `ShelfStrip`), ve offline-first
Drift `LibraryRepository` entegrasyonu tamamlandı.
`flutter analyze` temiz (0 issue), `flutter test` 102/102 yeşil.
Detay: [PROGRESS_FAZ8.md](PROGRESS_FAZ8.md).

## FAZ 7 — Sonuç ve Düzeltme (A7)

**Durum: KAPALI.**

Tarama sonuçları ekranı (`ScanResultsScreen`), açılır-kapanır kaynak görsel, mini `ShelfStrip`,
üç güven grubu (`Matched`, `Needs Review`, `Unrecognized`), baskı düzeltme sheet'i (`ReviewBottomSheet`),
yerel katalog ve form tabanlı arama ekranı (`ManualSearchScreen`), toplu onay ve Drift SQLite
(`scans`, `catalogBooks`, `userBooks`) ile `syncQueueDao` transactional yazımı tamamlandı.
`ProcessingScreen` tarama sonu yönlendirmesi bağlandı.
`flutter analyze` temiz (0 issue), `flutter test` 81/81 yeşil.
Detay: [PROGRESS_FAZ7.md](PROGRESS_FAZ7.md).

## FAZ 6 — Yakalama (A6)

**Durum: KAPALI.**

Kamera akışı, roll/pitch tesviye kapısı (±7°), manuel raf perspektif seçimi (QuadEditor),
bilinear inverse homography warp, 4 rotasyonlu OCR, sırt kümeleme ve kırpımların
`spine/captures/` dizinine dominant renkleriyle kaydedilmesi tamamlandı.
İşleniyor ekranında Hero animasyonu, sıralı stroke-dash sırt overlay ve archival terminal log
çalışıyor. İzin akışı ve web platform stubs (`UnsupportedError`) bağlandı.
`flutter analyze` temiz (0 issue), `flutter test` 68/68 yeşil.
Detay: [PROGRESS_FAZ6.md](PROGRESS_FAZ6.md).

## FAZ 5 — Eşleştirme Servisi (A5)

**Durum: KAPALI.**

Go eşleştirme servisi, trigram + FTS skorlama, güven bantları, fallback katmanı ve
golden gate tamamlandı (`c761a29`).

## FAZ 4 — Kitap İndeksi (A4)

**Durum: KAPALI.**

Open Library üç geçişli indeksleyici, Postgres COPY loader ve sorgu başarım kıyaslamaları
tamamlandı (`5950f3d`).

## FAZ 3 — Veri (A3)

**Durum: KAPALI.**

Supabase migration'ları (§6.1), komut başına ayrı RLS policy'leri, anonim auth
ve Drift yerel şeması + senkron kuyruğu yazıldı.

Kabul kriteri geçildi: `make db-test` → 17/17. Başka kullanıcının satırına
filtresiz select, id ile select, insert, update ve delete denendi; hiçbiri satır
döndürmedi ya da değiştirmedi. `flutter analyze` temiz, `flutter test` 58/58.

Blueprint §6.1'deki SQL iki yerde olduğu gibi çalışmıyordu (`unaccent` ve
`array_to_string` STABLE, generated column'a girmiyorlar); IMMUTABLE
sarmalayıcılarla düzeltildi. Docker bu makinede kullanılamadığı için suite düz
PostgreSQL üzerinde koşacak hale getirildi. Detay:
[PROGRESS_FAZ3.md](PROGRESS_FAZ3.md).

## FAZ 2 — Tasarım Sistemi (A2)

**Durum: KAPALI.**

`ShelfStrip` (3 varyant), `ConfidenceBadge`, `BookCard`, `SpineCropView`,
`AdaptiveSheet`, `MonoLabel`, `PrimaryButton`, `motion/` sabitleri ve
`design/gallery.dart` yazıldı. `flutter analyze` temiz, `flutter test` 47/47.

Kabul kriteri Chrome'da doğrulandı (emülatör değil — kullanıcı talimatı):
dokuz bölümün hepsi galeride tek tek görülüyor, koyu ve açık tema ayrı ayrı
kontrol edildi, Material ve Cupertino dalları ayrı ayrı açıldı.

Doğrulamada dört kusur bulunup düzeltildi: ışık temasında pirinç rengi zeminden
ayrışmıyordu, sheet chrome'u iki kez çiziliyordu, Cupertino dalında metin debug
stiliyle çiziliyordu, ve `ConfidenceBadge` Türkçe İ'yi bozuyordu. Detay:
[PROGRESS_FAZ2.md](PROGRESS_FAZ2.md).

## FAZ 1 — Temel (A1)

**Durum: Android tarafı KAPALI. iOS doğrulaması Faz 9'a ertelendi.**

Flutter iskeleti, tema motoru, adaptive kabuk, Drift bağlantısı ve CI kuruldu;
`flutter analyze` temiz, `flutter test` 22/22 yeşil.

Kabul kriteri Pixel 9 emülatöründe profile APK ile ölçüldü: uygulama açılıyor,
tema anahtarı SYSTEM → DARK → LIGHT → SYSTEM döngüsünü tamamlıyor, cold start
`TotalTime` 970–1405 ms (bütçe 2000 ms). Ölçüm detayı ve iOS erteleme gerekçesi:
[PROGRESS_FAZ1.md](PROGRESS_FAZ1.md).

## FAZ 0 — Doğruluk spike

**Durum: KAPALI (sentetik dataset ile doğrulandı).**

Yapıldı:
- [x] `packages/spine_clustering` — §7.3 kümeleme algoritması, saf Dart,
      Flutter'a bağımsız. 25 birim testi.
- [x] `spike/tool/vision_ocr.swift` — masaüstü OCR probu (Apple Vision).
      Dört rotasyonun orijinal görüntü uzayına geri eşlendiği doğrulandı.
- [x] `spike/lib/eval/` — §8.2 normalizasyon, §8.3 skorlama, §8.4 bantlar,
      metrikler, rapor üreteci. 28 birim testi.
- [x] `spike/lib/eval/crops.dart` — §7.3 adım 9, sırt kırpımı + baskın renk.
- [x] `spike/dataset/` — 20 adet sentetik raf görüntüsü (`spike/tool/gen_synthetic.dart`),
      `ground_truth.json` şeması.
- [x] `make eval` giriş noktası ve `spike/report.md` üretimi.
- [x] Boru hattı uçtan uca çalıştırıldı ve doğrulandı: %100 segmentasyon, %100 metin yakalama, %100 uçtan uca doğruluk.
- [x] Kullanıcı onayı alındı, Faz 0 kapatılıp Faz 6'ya geçildi (gerçek fotoğraflar eklendiğinde `make eval` regresyon kapısı olarak yeniden koşulabilir).

### Faz 0 bulguları

1. **Kaba geçiş sırt genişliği tahminini yarıya düşürebiliyor.** Blueprint
   §7.3 adım 6, sırt sınırını `medyan sırt genişliği × 0.6` boşluğa bağlıyor;
   ama sırt genişliği kaba bir ön kümelemeden tahmin ediliyor ve tek bir sırt
   üzerindeki iki metin satırı (başlık + yazar) o ön kümelemede ayrılırsa
   tahmin yarıya iner ve her şey aşırı bölünür. Karşılık olarak ikinci bir
   strateji eklendi: `GapStrategy.otsu`, boşluk dağılımına Otsu eşiği uygular
   ve sırt genişliği tahminine hiç ihtiyaç duymaz. Rapor ikisini yan yana
   ölçer; hangisinin kazandığı gerçek fotoğraflarla belli olur.

2. **İleri/geri okuma sırası mevcut skorlama katmanında hiçbir şey
   değiştirmiyor.** `pg_trgm` her kelimeyi ayrı doldurup 3-gram'a böler ve
   `approximateTextRank` küme tabanlıdır — ikisi de kelime sırasını görmez.
   Yani §7.3 adım 8'in ürettiği ters sorgu, ancak konum duyarlı Postgres
   `ts_rank` devreye girdiğinde (Faz 5) iş yapmaya başlar. Faz 5'te ölçülmeli;
   ölçülmezse ters sorgu boşuna bant genişliği harcar.

3. **Bant eşikleri tavana yakın.** §8.3 ağırlıklarıyla ulaşılabilir en yüksek
   skor 1.00'dır ama yayınevi ipucu çoğu sırtta yoktur; onsuz tavan 0.95, dil
   eşleşmesi de yoksa 0.85'tir. `MATCHED` eşiği 0.82 olduğundan, dil ipucu
   olmayan bir tarama pratikte neredeyse hiç `MATCHED` üretemez. Gerçek veri
   geldiğinde eşiklerin yeniden kalibre edilmesi gerekebilir; bu yüzden hepsi
   `MatchConfig` içinde parametre.

4. **Masaüstü OCR motoru cihazdakiyle aynı değil.** Spike Apple Vision
   kullanıyor, uygulama ML Kit kullanacak. Rapor motoru adıyla birlikte
   yazıyor. Faz 5 golden testi §9'a göre bu oranı ±%3 içinde yeniden
   üretmeli — üretemezse fark motor farkıdır, algoritma farkı değil.
