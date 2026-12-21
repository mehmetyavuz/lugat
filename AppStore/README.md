# App Store gönderimi — Lügat 2.0.0

Bu klasör mağaza sayfası için gerekenleri tutar. Metinler `metadata/tr/` altında, her alan
ayrı bir dosyada, App Store Connect'e olduğu gibi yapıştırılmaya hazır.

## Önce sizin karar vermeniz gerekenler

- [ ] **Sözlük verisinin lisansı.** `gts.sqlite3`, TDK'nın Güncel Türkçe Sözlük verisidir. Yayımlamadan
      önce dağıtım iznini netleştirin. App Review, başkasına ait içeriği izinsiz kullanan uygulamaları
      geri çevirir (Kural 5.2). İzin alınırsa, istenen kaynak satırını açıklamanın sonuna ve uygulamaya ekleyin.
- [x] **Gizlilik politikası adresi.** Yayında: https://mehmetyavuz.dev/apps/lugat/privacy
      (Türkçe/İngilizce). Kaynağı sitenin reposunda, `public/apps/lugat/privacy.html`; `privacy-policy.md`
      onun ilk taslağıdır, politika değişirse ikisini birlikte güncelleyin.
- [x] **Destek adresi.** Yayında: https://mehmetyavuz.dev/apps/lugat/support (kaynağı
      `public/apps/lugat/support.html`). İletişim e-postası: support-app@mehmetyavuz.dev

## Proje tarafı (hazır)

| Konu | Durum |
|---|---|
| Paket kimliği | `com.my.lugat` (eski uygulamayla aynı; 2.0.0 bir güncelleme olarak gider) |
| Saat ve widget kimlikleri | `com.my.lugat.watchkitapp`, `.widgets`, `.watchkitapp.widgets` |
| Ekip | `2ERGCGWXV3` (eski projeden), otomatik imzalama |
| Sürüm | 2.0.0 (1), dört pakette de aynı; `project.yml` içinde tek yerde. Aynı sürümle yeniden yüklerken `CURRENT_PROJECT_VERSION`'ı artırın |
| Gizlilik bildirimi | `LugatApp/Shared/PrivacyInfo.xcprivacy`, dört pakette de; GRDB kendi bildirimini taşıyor |
| Şifreleme | `ITSAppUsesNonExemptEncryption = NO` (ihracat uyumluluğu sorusu sorulmaz) |
| Simgeler | 1024 pt, alfa yok; iOS için açık, koyu ve renklendirilmiş; saat için ayrı simge |
| Açılış ekranı | `UILaunchScreen` (iOS 27'nin istediği) |
| İzin metinleri | Mikrofon, konuşma tanıma, Fotoğraflar'a ekleme (Türkçe) |

## App Store Connect alanları

- **Birincil dil:** Türkçe
- **Ad / alt başlık / anahtar kelimeler / tanıtım metni / açıklama / yenilikler:** `metadata/tr/*.txt`
- **Gizlilik politikası URL'si:** https://mehmetyavuz.dev/apps/lugat/privacy
- **Destek URL'si:** https://mehmetyavuz.dev/apps/lugat/support
- **Kategori:** Başvuru (Reference). İkinci kategori: Eğitim (Education)
- **Fiyat:** sizin kararınız
- **Telif hakkı:** `2026 <ad soyad>` (lisans netleşince sözlük verisinin sahibini de anın)

### Uygulama gizliliği ("App Privacy")

"Veri toplanıyor mu?" sorusuna **Hayır** deyin; sayfa "Veri Toplanmıyor" olarak görünür. Gerekçe:
ağ kodu yok, analiz yok, hesap yok; ses aygıtta yazıya çevrilir (`requiresOnDeviceRecognition`);
favoriler ve geçmiş yalnızca aygıtta ve eşleştirilmiş saatte durur (WatchConnectivity).

### Yaş sınırı

Sözlükte "argo" (935 anlam), "kaba konuşmada" ve "hakaret yollu" olarak işaretlenmiş anlamlar var.
Ankette **Küfür veya Kaba Mizah: Seyrek/Hafif** seçeneği dürüst cevaptır. Diğer bütün sorulara "Yok" deyin:
uygulamada web erişimi, kullanıcı içeriği, sohbet ya da satın alma yok.

### İnceleme notları (App Review'a, İngilizce)

```
Lügat is an offline Turkish dictionary. No account, no network access.

Try:
- Type "gönül" and open it: meanings, examples with authors, compound words, proverbs.
- Type "kitaplarımızdan" (an inflected form): the app offers its dictionary form "kitap".
- Type a description, e.g. "yağmurdan korunmak için kullanılan eşya": the app finds "şemsiye".
- Share an entry as an image card with the share button.

Voice search (microphone in the search field) uses on-device Turkish speech recognition only.
If the device has no Turkish dictation installed, the app explains how to enable it
(Settings > General > Keyboard > Dictation, add Turkish).

Widgets: "Günün Kelimesi" (word of the day) in Home Screen, Lock Screen and StandBy sizes.
The Apple Watch app runs independently and has complications.
```

## Ekran görüntüleri

`Tools/app-store-screenshots.sh` üretir (git'e girmez, `AppStore/screenshots/` altına yazar):

```
Tools/app-store-screenshots.sh iphone   # 6,9" — 1320×2868 (zorunlu boyut)
Tools/app-store-screenshots.sh ipad     # 13"  — 2064×2752 (iPad desteklendiği için zorunlu)
Tools/app-store-screenshots.sh watch    # Apple Watch Ultra — 422×514
Tools/app-store-screenshots.sh duo      # iPhone Duo — dış ekran 1398×2034, iç ekran 2853×2007
```

Sıra: 01 ana sayfa (günün kelimesi, favoriler, geçmiş) · 02 madde · 03 kök bulma ·
04 anlamdan kelime bulma · 05 atasözü sayfası (kart ve metin paylaşma düğmeleriyle). iPhone, iPad ve iPhone Duo
görüntülerini `LugatAppUITests/AppStoreScreenshots` çeker; normal test çalışmasında atlanır.

**iPhone Duo:** simctl menteşeyi oynatamaz. Betik önce aygıtın kapanmasını bekler, dış ekranın görüntülerini
(`duo/outer/`) alır, sonra aygıtın düz açılmasını bekler ve iç ekranın "açık kitap" görüntülerini (`duo/inner/`)
alır. Menteşeyi Xcode'un simülatör penceresinden çevirin. Duo görüntüleri isteğe bağlıdır ve ürün sayfasına
"iPhone Duo için" rozetini getirir; iOS 27.1 SDK'sıyla derlenen uygulamalar için Nisan 2027'den itibaren
zorunlu olacak. App Store Connect'te Duo için yükleme yeri henüz yok (Apple "bu yıl içinde" diyor); o gelene
kadar bu görüntüler bekler.

## Yükleme

1. Xcode'da Apple hesabınızla oturum açık olsun (`2ERGCGWXV3` ekibi).
2. Scheme **LugatApp**, hedef **Any iOS Device** → Product › Archive.
3. Organizer › Distribute App › App Store Connect.
4. App Store Connect'te 2.0.0 sürümünü açın, metinleri ve görüntüleri girin, derlemeyi seçip incelemeye gönderin.
