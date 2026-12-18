# Rafça Gizlilik Politikası / Privacy Policy

**Son Güncelleme / Last Updated:** 18 Aralık 2026

- **Canlı Gizlilik Sayfası / Live Privacy URL:** `https://rafca.kutluhangil.dev/privacy/`

---

## Türkçe

### 1. Temel Felsefemiz: Yerel Öncelikli ve Sıfır Gözetim
Rafça, fiziksel kitaplığınızı fotoğraflayarak dijitalleştirmenizi sağlayan bir arşiv aracıdır.
Tasarımımızın temeli kullanıcı gizliliğine ve veri egemenliğine dayanır:
- **Fotoğraflar ve Sırt Kırpımları Cihazınızda Kalır:** Çektiğiniz ham raf fotoğrafları ve ayrıştırılan kitap sırtı kırpımları yalnızca cihazınızın yerel depolama alanında (`ApplicationDocumentsDirectory/spine/captures/`) saklanır.
- **Görseller Buluta Aktarılmaz (Tek İsteğe Bağlı İstisna):** Ham raf fotoğrafları ve kamera akışları hiçbir zaman sunucuya yüklenmez. Tek istisna, tanınmayan bir kitap kartında kullanıcının açıkça **"AI ile Netleştir (Enhance)"** düğmesine basmasıdır; bu durumda yalnızca o tek sırt kırpımı tek seferlik metin çıkarımı için iletilir ve sunucuda saklanmaz.
- **Yalnızca Düz Metin İşlenir:** Eşleştirme servisine yalnızca yerel OCR motoru (Google ML Kit) tarafından okunan düz metin (başlık, yazar, yayıncı parçaları) şifreli HTTPS kanalı üzerinden gönderilir.
- **İzleme ve Reklam Yok:** Rafça'da üçüncü taraf reklam ağı, davranışsal profil çıkarma, veri simsarlığı veya çapraz uygulama takibi (cross-app tracking) bulunmaz.

### 2. Toplanan ve İşlenen Veriler
- **Kamera Erişimi:** Yalnızca raf tarama işlemi sırasında anlık fotoğraf çekmek ve roll/pitch tesviye sensörüyle düz açıyı sağlamak için kullanılır. Sürekli video kaydı yapılmaz.
- **OCR Metinleri:** Kitap eşleştirmesi yapabilmek için sırt üzerinden okunan karakter dizileri Open Library / yerel katalog indeksinde sorgulanır.
- **Kütüphane Kayıtları:** Eklediğiniz kitaplar, oluşturduğunuz raflar ve okuma durumları cihazınızdaki yerel SQLite (Drift) veritabanında tutulur.
- **İsteğe Bağlı Bulut Yedekleme:** Bulut varsayılan olarak kapalıdır. Yedekleme ve geri yükleme için Supabase e-posta adresinizle kimliğinizi doğrular. Eşitlemeyi açarsanız hesap kimliğinizle birlikte kitap bilgileri, okuma durumları, raflar, tarama sayıları, ödünç alanların adları, iletişim bilgileri, tarihler ve notlar saklanır. Paylaşma izniniz olmayan bilgileri girmeyin. Erişim, hesap bazında satır düzeyi güvenlikle sınırlandırılır.
- **Hata ve Tanılama Kayıtları:** Uygulamanın kararlılığını sağlamak amacıyla anonimleştirilmiş çökme raporları ve performans metrikleri (kişisel veya görsel veri içermeksizin) toplanabilir.

### 3. Kullanıcı Hakları ve Veri Kontrolü
- **Dışa Aktarma:** CSV onaylanan kitapları içerir. JSON yedeği ödünç bilgilerini de içerir ve şifresizdir. Dosyayı güvenli bir yerde saklayın.
- **Kalıcı Silme:** Kütüphaneyi Sıfırla yerel kütüphane kayıtlarını siler. Görsel dosyaları, dışa aktarılan yedekler ve bulut verileri ayrıca yönetilir. Bulut hesabınızı ve kayıtlarınızı silme talebi için aşağıdaki iletişim adresini kullanın.

---

## English

### 1. Core Principle: Local-First & Zero Surveillance
Rafca is an archival tool designed to digitize physical bookshelves from a single photograph.
Privacy by design is our foundation:
- **Photos Stay on Your Device:** Original bookshelf captures and segmented spine crops reside exclusively in your device's local application storage (`ApplicationDocumentsDirectory/spine/captures/`).
- **No Images in the Cloud (Single Opt-In Exception):** Raw shelf photos and camera streams are never uploaded. The sole exception is when you explicitly tap **"Enhance with AI"** on an unrecognized book card: only that single spine crop is transmitted once for text transcription and is never stored on any server.
- **Plain Text Processing Only:** Only plain text recognized locally by on-device OCR (book title, author, publisher tokens) is securely transmitted via HTTPS for catalog matching.
- **No Ads, No Tracking:** Rafca contains no third-party ad networks, no behavioural profiling, and no cross-app tracking.

### 2. Data Collection and Usage
- **Camera Access:** Used strictly during active shelf scanning to capture still images with roll/pitch guidance. No persistent video stream is recorded.
- **OCR Text Tokens:** Text recognized on book spines is matched against our Open Library derived catalog index.
- **Local Library Storage:** Book records, shelf arrangements, and reading statuses are stored locally on your device in an encrypted SQLite database via Drift.
- **Optional Cloud Sync:** Cloud sync is off by default. Supabase uses your email for backup and recovery authentication. Enabling sync stores your account ID, book details, reading status, shelves, scan counts, borrower names and contact details, dates and notes. Only enter information you have permission to share. Row-level security restricts access by account.
- **Diagnostics:** Optional, non-identifiable crash events and performance telemetry may be collected strictly to improve application stability.

### 3. User Ownership & Data Rights
- **Export Anytime:** CSV includes confirmed books. JSON backups include loan records and are unencrypted. Keep them private.
- **Local Reset:** Reset Library clears local library records. Image files, exported backups and cloud copies are separate. Contact us below to request removal of your cloud account and records.

---

**İletişim / Contact:** kutluhangul@windowslive.com — Kutluhan Gül
