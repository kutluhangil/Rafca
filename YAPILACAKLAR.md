# Rafça — Yapılacaklar (Yayın Öncesi Manuel Adımlar)

> **Tarih:** 2 Aralık 2026  
> **Durum:** Kod tabanı, testler (Flutter 192/192, Dart 53/53, Go 36/36), GitHub Actions CI, canlı backend (`https://rafca-match.kutluhangil.dev`), canlı site + gizlilik politikası (`https://rafca.kutluhangil.dev/privacy/`), Android release APK (< 45 MB) ve iOS Xcode simulator derlemesi tamamlandı.  
> Bu dosya yalnızca **geliştirici hesabın, fiziksel cihazların veya özel anahtarların** gerektiği son manuel adımları içerir.

---

## 1. Sunucudaki 13 GB Open Library Yüklemesini Kontrol Et (İsteğe Bağlı)

- [ ] `macmini-server` üzerindeki 1 TB diskte (`/srv/data/apps/rafca-openlibrary/`) arka planda çalışan tam `ol_dump_2026-10-31` indirmesinin ve Postgres yüklemesinin bittiğini doğrula.
  - Not: İndirme sürerken bile `rafca-match-postgres-1` zaten **672.567** kitapla (`5.464` Türkçe, `667.087` İngilizce) canlı hizmet veriyor.

```bash
# Mac terminalinde:
ssh kutluhan@macmini-server 'tail -n 20 /srv/data/apps/rafca-openlibrary/ingest.log'
```

- [ ] Çıktıda `ALL DONE` gördükten sonra toplam kayıt sayısını kontrol et:

```bash
# Mac terminalinde:
ssh kutluhan@macmini-server 'docker exec rafca-match-postgres-1 psql -U rafca -d rafca -c "SELECT count(*) AS total, count(*) FILTER (WHERE language='\''tur'\'') AS tur, count(*) FILTER (WHERE language='\''eng'\'') AS eng FROM books_index;"'
```

---

## 2. Android Üretim İmzalama Anahtarını (Keystore) Oluştur

> **Kritik uyarı:** `.jks` dosyasını ve şifrelerini güvenli bir yere (ör. şifre yöneticisi + şifreli harici yedek) kaydet. Keystore kaybolursa Google Play Store'da aynı paket adıyla (`com.kutluhangil.rafca`) güncelleme yayınlayamazsın. Bu dosyaları **asla** git'e commit etme (`.gitignore` koruyor).

- [ ] Upload keystore oluştur:

```bash
# Mac terminalinde:
keytool -genkey -v -keystore ~/rafca-upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias rafca-upload
```

- [ ] `app/android/key.properties.example` dosyasını `app/android/key.properties` olarak kopyala ve kendi şifre/yolunla doldur:

```bash
# Mac terminalinde:
cp /Volumes/ProjectClaude/Rafca/app/android/key.properties.example \
   /Volumes/ProjectClaude/Rafca/app/android/key.properties
```

- [ ] İmzalı Play Store App Bundle (`.aab`) üret:

```bash
# Mac terminalinde:
cd /Volumes/ProjectClaude/Rafca/app && flutter build appbundle --release
```

  Çıktı yolu: `app/build/app/outputs/bundle/release/app-release.aab`

---

## 3. (Opsiyonel) AI "Enhance" ve Supabase Bulut Yedekleme Anahtarları

Bu iki özellik isteğe bağlıdır; anahtar girilmezse uygulama %100 yerel öncelikli olarak sorunsuz çalışır.

### A. AI Enhance (`/v1/enhance` — okunamayan tek sırtı VLM ile okuma)
- [ ] **Mac'te** `deploy/match/.env` dosyasına OpenAI-uyumlu VLM bilgilerini ekle:
  - `VLM_API_KEY=...`
  - `VLM_ENDPOINT=https://api.openai.com/v1/chat/completions` (veya uyumlu başka sağlayıcı)
  - `VLM_MODEL=gpt-4o-mini` (veya seçtiğin vision modeli)
- [ ] Sunucudaki `matchd` konteynerini yeni `.env` ile yenile:

```bash
# Mac terminalinde:
cd /Volumes/ProjectClaude/Rafca/deploy/match && docker --context macmini compose up -d
```

### B. Supabase Bulut Senkronizasyonu (Opsiyonel Yedekleme)
- [ ] [Supabase](https://supabase.com/) üzerinde yeni bir proje oluştur.
- [ ] **Authentication → Providers → Anonymous Sign-Ins** seçeneğini aç.
- [ ] `supabase/migrations/` altındaki 4 SQL dosyasını tarih sırasıyla (20260827 → 20261202) SQL Editor veya `supabase db push` ile uygula:
  1. `20260827090000_extensions.sql`
  2. `20260827090100_books_index.sql`
  3. `20260827090200_user_data.sql`
  4. `20261202090000_book_loans_and_shelf_position.sql`
- [ ] Yayın derlemesini Supabase tanımlarıyla al:

```bash
# Mac terminalinde:
cd /Volumes/ProjectClaude/Rafca/app && flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://<PROJE_ID>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<ANON_VEYA_PUBLISHABLE_KEY>
```

---

## 4. Gerçek Cihazda Uçtan Uca Test (Android + iPhone)

- [ ] Android telefon bağlayıp gerçek kitap rafında uçtan uca test et:
  - İlk açılış 3 ekranlı Onboarding akışı
  - Kamera tesviye kilidi (±7°), köşe kırpma, 4 yönlü OCR ve `https://rafca-match.kutluhangil.dev` eşleştirmesi
  - REVIEW / UNKNOWN kartları inceleme, manuel katalog araması, barkod (ISBN) tarama
  - Canlı AR Raf Lensi (`CANLI AR`)
  - Kitap düzenleme, raf atama, ödünç verme/iade, CSV/JSON dışa aktarma, tema & dil kalıcılığı (uygulamayı kapatıp açınca korunuyor mu)
- [ ] iPhone üzerinde aynı ana akışları doğrula (Cupertino navigasyon, kamera/fotoğraf izin metinleri).
- [ ] (Önerilen) Gerçek ev/ofis raflarından 10–20 fotoğraf çekip `spike/dataset/` içine ekle, `ground_truth.json` ile **Mac terminalinde** `make eval` çalıştırarak gerçek dünya doğruluğunu ölç.

---

## 5. Mağaza Ekran Görüntüleri ve Grafikleri

- [ ] `docs/store/SCREENSHOTS_SPEC.md` ölçülerine göre gerçek cihaz ekran görüntülerini çek:
  - iPhone 6.7" (`1290x2796`) ve 6.5" (`1242x2688`)
  - Android telefon (`1080x1920` veya `1080x2400`)
- [ ] Google Play Console için `1024x500` **Feature Graphic** (Özellik Grafiği) görselini hazırla.
- [ ] Mağaza açıklamalarını `docs/store/STORE_LISTINGS_TR.md` ve `docs/store/STORE_LISTINGS_EN.md` dosyalarından kopyala.

---

## 6. Google Play Store — 14 Günlük Kapalı Test ve Yayın

- [ ] `docs/store/play_testers_import.csv` içindeki örnek e-postaları en az **12 gerçek Google hesabı** ile değiştir.
- [ ] Google Play Console'da yeni uygulama oluştur (`com.kutluhangil.rafca`), gizlilik politikası adresini `https://rafca.kutluhangil.dev/privacy/` olarak gir.
- [ ] **App Content → Data Safety** formunu `docs/privacy/PLAY_DATA_SAFETY.md` rehberine göre doldur.
- [ ] `app-release.aab` dosyasını **Closed Testing** kanalına yükle, 12+ test kullanıcısını davet et (`docs/store/PLAY_CLOSED_TEST_PLAN.md` ve `docs/store/TESTER_RECRUITMENT.md`).
- [ ] **14 gün kesintisiz** kapalı test tamamlandığında **Apply for Production** adımını başlat.

---

## 7. Apple App Store Connect — TestFlight ve Yayın

- [ ] **Mac'te** Xcode ile workspace'i aç:

```bash
# Mac terminalinde:
open /Volumes/ProjectClaude/Rafca/app/ios/Runner.xcworkspace
```

- [ ] Xcode içinde **Runner → Signing & Capabilities** sekmesinde kendi Apple Developer Team'ini seç (`Bundle Identifier: com.kutluhangil.rafca`).
- [ ] Hedefi **Any iOS Device (arm64)** yapıp **Product → Archive** çalıştır ve **Distribute App → App Store Connect** ile yükle.
- [ ] App Store Connect'te gizlilik politikası (`https://rafca.kutluhangil.dev/privacy/`), App Privacy / Nutrition Label (`docs/privacy/APP_STORE_NUTRITION_LABEL.md`) ve uygulama bilgilerini (`docs/store/APP_STORE_CONNECT.md`) doldur.
- [ ] `docs/store/testflight_testers_import.csv` içindeki örnek adresleri gerçek test kullanıcılarıyla doldurup TestFlight dağıtımını başlat, ardından App Store Review'a gönder.

---

## Referans Bağlantıları

- **Tanıtım sitesi:** `https://rafca.kutluhangil.dev`
- **Gizlilik politikası:** `https://rafca.kutluhangil.dev/privacy/`
- **Eşleştirme API sağlık kontrolü:** `https://rafca-match.kutluhangil.dev/v1/health`
- **Teknik kontrol listesi:** `docs/RELEASE_CHECKLIST.md`
- **Faz geçmişi:** `docs/PROGRESS.md`
