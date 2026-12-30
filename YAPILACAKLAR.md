# Rafça — Yapılacaklar (Yayın Öncesi Manuel Adımlar)

30 Aralık 2026 tarihinde güncellendi. Faz 3 (tasarım/erişilebilirlik/görseller) ve Faz 4 yerel imzalı üretim derlemeleri (`.aab`, `.apk`, `.ipa`) tamamlandı; gerçek raf testleri (Faz 2) ertelenmiş durumda.

## 1. Open Library

- [x] Yükleme 2 Aralık’ta tamamlandı. 18 Aralık kontrolünde 2.266.266 kitap ve 130.146 Türkçe kayıt doğrulandı.

## 2. Android Üretim İmzalama Anahtarını (Keystore) Oluştur

> **Kritik uyarı:** `.jks` dosyasını ve şifrelerini güvenli bir yere (ör. şifre yöneticisi + şifreli harici yedek) kaydet. Keystore kaybolursa Google Play Store'da aynı paket adıyla (`com.kutluhangil.rafca`) güncelleme yayınlayamazsın. Bu dosyaları **asla** git'e commit etme (`.gitignore` koruyor).

- [x] Upload keystore oluşturuldu (`Mobile Applications/Rafca/Anahtarlar/rafca-upload-keystore.jks`, `chmod 600`) ve `macmini-server:/srv/data/backups/rafca/`'ya SHA-256 doğrulamalı yedeklendi (30 Aralık 2026).
- [x] `app/android/key.properties` yapılandırıldı (git dışı).
- [x] İmzalı Play Store App Bundle (`app/build/app/outputs/bundle/release/app-release.aab`, 91.0 MB) ve split APK'lar (`arm64-v8a`: 44.21 MB < 45 MB bütçe) derlenip doğrulandı (30 Aralık 2026).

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
- [ ] Supabase e-posta girişini aç. Giriş, kayıt onayı ve eski anonim hesabı bağlama için e-posta şablonlarında tek kullanımlık kodu (`{{ .Token }}`) göster. Yeni telefonda aynı e-postayla boş kütüphaneye geri yüklemeyi test et.
- [x] Güncel gizlilik sayfası (`destek@kutluhangil.dev` ve 30 Aralık 2026 güncellemesiyle) `rafca.kutluhangil.dev/privacy/` üzerinde canlıya alındı. Bulut hesabı silme sürecini Supabase açılınca doğrula.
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

- [x] TR ve EN Android (`1080x2400`), iOS (`1290x2796`) mağaza ekran görüntüleri ile `1024x500` Google Play **Feature Graphic** görselleri yenilenip `Mobile Applications/Rafca/Gorseller/` klasörüne kopyalandı (30 Aralık 2026).
- [ ] (Opsiyonel) Gerçek cihaz testinden sonra pazarlama çerçevelerini gerçek telefon yakalamalarıyla değiştirebilirsin.
- [ ] Mağaza açıklamalarını `Mobile Applications/Rafca/Magaza metinleri/` (veya `docs/store/STORE_LISTINGS_*.md`) dosyalarından konsollara yapıştır.

---

## 6. Google Play Store — 14 Günlük Kapalı Test ve Yayın

- [ ] `docs/store/play_testers_import.csv` içindeki örnek e-postaları en az **12 gerçek Google hesabı** ile değiştir.
- [ ] Google Play Console'da yeni uygulama oluştur (`com.kutluhangil.rafca`), gizlilik politikası adresini `https://rafca.kutluhangil.dev/privacy/` olarak gir.
- [ ] **App Content → Data Safety** formunu `docs/privacy/PLAY_DATA_SAFETY.md` rehberine göre doldur.
- [ ] `app-release.aab` dosyasını **Closed Testing** kanalına yükle, 12+ test kullanıcısını davet et (`docs/store/PLAY_CLOSED_TEST_PLAN.md` ve `docs/store/TESTER_RECRUITMENT.md`).
- [ ] **14 gün kesintisiz** kapalı test tamamlandığında **Apply for Production** adımını başlat.

---

## 7. Apple App Store Connect — TestFlight ve Yayın

- [x] `DEVELOPMENT_TEAM = 524A9HK5YP` ayarlandı ve imzalı App Store `.ipa` paketi (`app/build/ios/ipa/`, 52.1 MB) ile `Runner.xcarchive` oluşturuldu (30 Aralık 2026).
- [ ] `app/build/ios/ipa/*.ipa` dosyasını Apple Transporter (veya Xcode Organizer) ile App Store Connect'e yükle.
- [ ] App Store Connect'te uygulama kaydı (`com.kutluhangil.rafca`), gizlilik politikası (`https://rafca.kutluhangil.dev/privacy/`), App Privacy / Nutrition Label (`docs/privacy/APP_STORE_NUTRITION_LABEL.md`) ve uygulama bilgilerini (`docs/store/APP_STORE_CONNECT.md`) tamamla.
- [ ] `docs/store/testflight_testers_import.csv` içindeki örnek adresleri gerçek test kullanıcılarıyla doldurup TestFlight dağıtımını başlat, ardından App Store Review'a gönder.

---

## Referans Bağlantıları

- **Tanıtım sitesi:** `https://rafca.kutluhangil.dev`
- **Gizlilik politikası:** `https://rafca.kutluhangil.dev/privacy/`
- **Eşleştirme API sağlık kontrolü:** `https://rafca-match.kutluhangil.dev/v1/health`
- **Teknik kontrol listesi:** `docs/RELEASE_CHECKLIST.md`
- **Faz geçmişi:** `docs/PROGRESS.md`
