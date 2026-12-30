# Rafça — Mağaza ve Yayın İnceleme Kontrol Listesi (Release Checklist)

**Uygulama Adı:** Rafça (İngilizce: Rafca — Bookshelf Scanner)
**Paket Tanımlayıcı (Package ID / Bundle ID):** `com.kutluhangil.rafca`
**Sürüm:** 1.0.0 (Build 1)
**Güncelleme:** 2 Aralık 2026
**Kaynak Plan:** `SPINE_BLUEPRINT.md` §448

---

## 1. Otomatik & Teknik Hazırlık (Doğrulandı)

### A. Kod Tabanı, Testler ve CI/CD
- [x] **Statik Kod Analizi:** `flutter analyze --fatal-infos` → 0 uyarı, 0 hata.
- [x] **Dart Paketleri Testleri:** `packages/spine_clustering` (25/25) ve `spike` (28/28) yeşil.
- [x] **Go Servis Testleri:** `services/match` (25/25) ve `services/index` (11/11) `go vet` + `go test` yeşil.
- [x] **Flutter Uygulama Testleri:** 192 birim ve widget testinin tamamı yeşil (`flutter test`).
- [x] **Üretilen Dosyalar (Codegen):** Drift (`app_database.g.dart`, `sync_queue_dao.g.dart`) ve Riverpod (`*.g.dart`) güncel (`dart run build_runner build`).
- [x] **Performans Bütçeleri Scripti:** `scripts/check_performance_budgets.sh` CI'a entegre ve geçiyor (bundled asset: 2.2 MB / 15 MB bütçe; `app-arm64-v8a-release.apk`: **44.52 MB** < 45 MB bütçe).
- [x] **Sıfır Sabit Kodlanmış Kullanıcı Metni:** TR (`app_tr.arb`) ve EN (`app_en.arb`) üzerinden tüm metinler `AppLocalizations` altında.

### B. Uygulama İşlevselliği & Mağaza Kılavuzları
- [x] **İlk Açılış Akışı (Onboarding):** 3 ekranlı Nocturnal Archivist tanıtım akışı (`OnboardingScreen`) ve `SharedPreferences` kalıcılığı.
- [x] **Giriş Zorunluluğu Yok (Guideline 2.1 / 5.1.1):** Uygulama hesap açmadan tam işlevsel yerel kütüphane olarak çalışıyor.
- [x] **Sahte / Boş Buton Yok (Guideline 2.1):** `Design Gallery` yalnız `kDebugMode`'da görünür; `SUPABASE_URL` / `SUPABASE_ANON_KEY` verilmemiş derlemelerde Bulut Senkronizasyonu anahtarı dürüstçe devre dışı bırakılır ve yerel-öncelikli bilgi gösterilir.
- [x] **Tema & HIG Uyumu:** Koyu Gece (Dark) / Gündüz (Light) / Sistem temaları ve dil seçimi `SharedPreferences` ile kalıcı; iOS Cupertino (`AdaptiveScaffold`, `AdaptiveSheet`) uyumlu; yerel `Literata`, `Inter`, `IBM Plex Mono` fontları paket içinde.
- [x] **Kullanıcı Verisini Silme:** Ayarlar → Kütüphaneyi Sıfırla (`clearAllData`) + CSV/JSON dışa aktarma.
- [x] **Manifest & İzin Açıklamaları:** Android `INTERNET` + `CAMERA` izinleri ve `Rafça` etiketi; iOS `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `ITSAppUsesNonExemptEncryption = false`, deployment target `15.5`.
- [x] **Android Release Build & ProGuard/R8:** `app/android/app/build.gradle.kts` `key.properties` imza desteği ve `proguard-rules.pro` (ML Kit opsiyonel non-Latin kuralları) ile `flutter build apk --release --split-per-abi` doğrulandı (`armeabi-v7a` 36.5 MB, `arm64-v8a` < 45 MB bütçe).
- [x] **iOS CocoaPods & Xcode Build:** `sentry_flutter ^10.7.0` güncellemesiyle Xcode 27 / SPM uyumluluğu sağlandı; `pod install` ve `flutter build ios --simulator --no-codesign` (`Runner.app`) hatasız derlendi.
- [x] **Veri Şeması & RLS:** Supabase `user_books.shelf_position` ve `book_loans` migration'ı (`supabase/migrations/20261202090000_book_loans_and_shelf_position.sql`) PostgreSQL 16/17 üzerinde doğrulandı; `CloudSyncService` + `SyncQueueDao` drainer'ı ham fotoğraf (`capture_path`) aktarmadan senkronize eder.

- [x] Faz 1 için yerel JSON ve sahte sunucuyla bulut geri yükleme, kuyruk yarışları ve imzasız release engeli sınandı.
- [x] Üretim anahtarıyla yeni sürümün boyutu ölçüldü (`app-arm64-v8a-release.apk`: **44.21 MB** < 45 MB bütçe; `app-release.aab`: 91.0 MB; `scripts/check_performance_budgets.sh` geçti — 30 Aralık 2026).
- [x] iOS üretim arşivi ve imzalı App Store `.ipa` paketi (`524A9HK5YP` Team ID, 52.1 MB) oluşturuldu (30 Aralık 2026).
- [ ] E-posta koduyla giriş ve ikinci cihazda kurtarmayı canlı Supabase üzerinde test et.
- [x] Gizlilik sayfasının güncel metni ve `destek@kutluhangil.dev` iletişim adresi `rafca.kutluhangil.dev` üzerinde canlıya alındı (30 Aralık 2026).

### C. Canlı Altyapı (`macmini-server` + Cloudflare Tunnel)
- [x] **Eşleştirme API'si:** `https://rafca-match.kutluhangil.dev` (`/v1/health`, `/v1/match`, `/v1/enhance`), TLS/HTTPS, PostgreSQL 17 `pg_trgm` + `tsvector` + Open Library Search fallback.
- [x] **Tanıtım & Gizlilik Politikası Sitesi:** `https://rafca.kutluhangil.dev` ve `https://rafca.kutluhangil.dev/privacy/` HTTP 200 canlı.
- [x] **Gizlilik Beyanları:** `docs/privacy/PRIVACY_POLICY.md`, `APP_STORE_NUTRITION_LABEL.md`, `PLAY_DATA_SAFETY.md` güncel canlı URL ile hazır.

---

## 2. Mağaza & Geliştirici Adımları

- [x] **Android Üretim İmzalama Anahtarı & `.aab`:** Upload keystore (`rafca-upload-keystore.jks`) ve `key.properties` üretilip `Mobile Applications/Rafca/Anahtarlar/` ile `macmini-server:/srv/data/backups/rafca/`'ya (SHA-256 doğrulamalı) yedeklendi; imzalı `app-release.aab` derlendi (30 Aralık 2026).
- [x] **Mağaza Ekran Görüntüleri & Grafikleri:** Kırpılmış başlıklar ve çeviri eksikleri giderilerek TR/EN Android (`1080x2400`), iOS (`1290x2796`) ve Play Feature Graphic (`1024x500`) görselleri yenilenip `Mobile Applications/Rafca/Gorseller/` içine kopyalandı (30 Aralık 2026).
- [x] **Apple Developer İmzalama & `.ipa`:** `DEVELOPMENT_TEAM = 524A9HK5YP` ayarlandı ve imzalı `app/build/ios/ipa/*.ipa` (52.1 MB) derlendi (30 Aralık 2026).
- [ ] **Opsiyonel Bulut & Enhance Anahtarları:** İstenirse `deploy/match/.env` içine `VLM_API_KEY` (AI Enhance için) eklemek; bulut senkronizasyonu aktif edilecekse Supabase projesi açıp migration'ları uygulamak ve derlemede `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` geçmek.
- [ ] **Gerçek Cihaz Doğrulaması (Ertelenen Faz 2):** Fiziksel Android ve iOS telefonda kamera tarama (tesviye + kırpma + 4 yön OCR + `/v1/match`), barkod (ISBN) ve canlı AR lens akışlarını test etmek; `spike/dataset/` içine gerçek raf fotoğrafları ekleyip `make eval` çalıştırmak.
- [ ] **Test Kullanıcı Listeleri:** `docs/store/play_testers_import.csv` ve `docs/store/testflight_testers_import.csv` içindeki örnek adresleri gerçek 12+ test kullanıcısıyla doldurmak.
- [ ] **Google Play 14 Günlük Kapalı Test & Production Başvurusu:** İmzalı `app-release.aab` yükleyip 12+ kullanıcıyla 14 gün kesintisiz kapalı test yürütmek, ardından Production başvurusu yapmak.
- [ ] **Apple App Store Connect / TestFlight:** İmzalı `.ipa` paketini Transporter / Xcode ile App Store Connect'e yükleyip TestFlight ve App Store incelemesine göndermek.
