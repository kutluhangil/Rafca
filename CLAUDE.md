# Rafça — proje kuralları

> Ürün: raf fotoğrafından kitap sırtlarını tanıyıp fiziksel kütüphaneyi dijitalleştiren mobil uygulama.
> Yürütme planı: `SPINE_BLUEPRINT.md`. Fazlar sırayla, kabul kriteri geçilmeden sonrakine geçilmez.

## Ad ve kimlik
- Kullanıcıya görünen ad: **Rafça** (blueprint'teki "SPINE" kod adıdır, UI'da kullanılmaz).
- Kod içi tanımlayıcılar İngilizce kalır: `SpineColors`, `ShelfStrip`, `SpineCandidate`.
- Package / bundle id: `com.kutluhangil.rafca` (Android + iOS aynı).

## Git kuralları
- Faz aralarında `git commit` ve `git push` YAPILIR (kullanıcı talimatı,
  2026-08-26). Bir fazın kabul kriterleri geçtikten sonra o fazın işi
  commit'lenir ve `origin/main`'e push edilir.
- Commit ve push ayrı komutlardır, zincirlenmez. Faz ortasında commit atılmaz.
- Branch AÇILMAZ (`git branch`, `git checkout -b` yok). Çalışma `main`
  üzerinde kalır.
- Commit mesajlarına "Co-Authored-By: Claude" veya herhangi bir AI/Claude
  atfı EKLENMEZ. GitHub Contributors listesinde yalnızca Kutluhan görünür.
- Commit mesajları İngilizce yazılır.

## Platform kararı
Flutter 3.44+ tek kod tabanı, iOS + Android. Backend ortak.
Sıra: önce Android'de doğrulanır, sonra iOS adaptive katmanı + platform testleri.
Özellik kodu asla `Platform.isIOS` kontrolü yapmaz — yalnızca `app/lib/design/adaptive/` bileşenlerini çağırır.

### Faz içi doğrulama yüzeyi
Faz çalışması sırasında görsel doğrulama **Chrome'da (`flutter run -d chrome`)**
yapılır, emülatörde değil (kullanıcı talimatı, 2026-08-26). Emülatör ve fiziksel
cihaz doğrulaması tüm fazlar bittikten sonra toplu yapılır.

Web yalnızca bir geliştirme/önizleme yüzeyidir, dağıtım hedefi DEĞİLDİR.
Bu yüzden cihaza bağlı katmanlar (Drift/SQLite, kamera, ML Kit) web'de
koşullu import ile ayrılır ve web dalı sessizce geri düşmez — açıkça
`UnsupportedError` fırlatır.

## Stack (sabit, tartışmaya kapalı)
| Katman | Karar |
|--------|-------|
| Mobil | Flutter 3.44 stable, Dart 3.12 |
| State | Riverpod 2 (code-gen'li) |
| Routing | go_router |
| Yerel DB | Drift (SQLite) |
| OCR (cihaz) | google_mlkit_text_recognition |
| OCR (spike/masaüstü) | Apple Vision CLI (`spike/tool/vision_ocr.swift`) |
| Kamera | camera + sensors_plus |
| Backend | Go 1.2x, `net/http` + `pgx` |
| DB/Auth/Storage | Supabase (önce yerel Docker, sonra bulut) |
| Dağıtım | Docker Compose + Cloudflare Tunnel |

## Klasör sahiplikleri
| Ajan | Sahip olduğu yollar |
|------|--------------------|
| A0 Spike | `/spike/**` |
| A1 Foundation | `/app/lib/core/**`, `/app/pubspec.yaml`, `/.github/**` |
| A2 Design System | `/app/lib/design/**` |
| A3 Data | `/supabase/**` |
| A4 Index | `/services/index/**` |
| A5 Match | `/services/match/**` |
| A6 Capture | `/app/lib/features/capture/**` |
| A7 Review | `/app/lib/features/review/**` |
| A8 Library | `/app/lib/features/library/**` |
| A9 Release | `/app/android/**`, `/app/ios/**`, `/docs/**` |

Paylaşılan saf Dart kütüphanesi: `/packages/spine_clustering/**` (Flutter'a bağımsız, hem `/spike` hem `/app` kullanır).

Bir ajan yalnızca kendi sahip olduğu dosyaları değiştirir. Başka bir ajanın dosyasına dokunmak gerekiyorsa faz durdurulur ve rapor edilir.

## Design direction: Vizör (Apple, Liquid Glass)
Kullanıcı kararı, 2026-12-31. Eski `stitch-nocturnal-archivist` yönü ve onun DESIGN.md'si geçersizdir.
Yeni bir design skill sorulmaz, bu satır kararı kaydeder.

- **Ana ekran (Vizör):** arkada raf (`ShelfScene`), önünde sürüklenen buzlu cam "Kitaplık" sayfası, arada deklanşör.
- **Kitap detayı (Canlı Raf):** bulanık raf, parmakla dönen `Book3D`, altta koyu cam panel (`BookGlassPanel`).
- **Kapaklara göz atma (Ambiyans, `/browse`):** ekran öndeki kitabın rengini alır, altta sırt şeridi.
- **Tarama (Vitrin):** `ScanPanel`; yelpaze kapaklar, yenile + "N kitabı ekle".
- **İlk açılış turu:** gerçek ekranlar + bellekteki `DemoLibraryRepository`. Tur sürerken gerçek veritabanına asla yazılmaz.
- Demo kapakları (`app/assets/demo/`) Gemini üretimidir ve yazısızdır; başlığı uygulama dizer. Kitap ve yazar adları kurgusaldır, gerçek marka kullanılmaz. Açık renkli görselin adı `_light.webp` ile biter (koyu yazı).

Sabitler:
- Cam yalnız kromda (bar, panel, yüzen düğme); içerik opak. Tek vurgu rengi Apple Blue.
- Radius: kart 14, yüzen cam panel 34, kitaplık sayfası 38, buton kapsül.
- Spacing skalası: 4 / 8 / 12 / 16 / 24 / 32 / 48. Dokunma hedefi en az 44.
- Düğme ve menü yazıları cümle düzeninde; BÜYÜK HARF kullanılmaz.
- Fontlar `assets/fonts/` altına gömülür, `google_fonts` paketi KULLANILMAZ.
- Hiçbir animasyon 400ms'i geçmez; reduce-motion açıkken hepsi 120ms crossfade.

## Yerelleştirme
TR + EN. Cihaz dili takip edilir, desteklenmiyorsa **TR**'ye düşer.
Kullanıcıya görünen tek bir metin bile sabit kodlanmaz — hepsi ARB dosyalarında.

## Gizlilik (sabit kural)
Ham raf fotoğrafı ve sırt kırpımları **varsayılan olarak yalnızca cihazda** tutulur.
Sunucuya giden tek şey: OCR düz metni. Tek istisna — kullanıcı "Enhance"e basarsa yalnızca o tek sırt kırpımı gider.

## v1 kapsam dışı (eklenmeyecek)
Sosyal akış / takip / yorum / puanlama · okuma istatistikleri · plak-VHS-board game UI'ı ·
çoklu cihaz gerçek zamanlı senkron · kitap satın alma / affiliate.

## Her fazın sonunda
`flutter analyze` temiz · testler yeşil · kabul kriterleri işaretli · ilerleme `docs/PROGRESS.md`'ye yazılır · kontroller geçtiyse commit ve push yapılır (AI imzası yok).
