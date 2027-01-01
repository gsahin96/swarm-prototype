# Handoff: Swarm prototipi

Son güncelleme: 1 Ocak 2027. Her sohbetin başında okunacak kısa özet burası; ayrıntı konu konu `notlar/` içinde, yalnızca işine yarayanı aç. Günlük kurallar [CLAUDE.md](CLAUDE.md) içinde.

| Ne yapacaksan | Oku |
|---|---|
| Sınıf, silah, kart, harita, kule, zorluk | [notlar/oyun.md](notlar/oyun.md) |
| Kod yazmak, derlemek, co-op, animasyon, güncelleyici, hesap; öğrenilen dersler | [notlar/mimari.md](notlar/mimari.md) |
| Model, harita, efekt, Blender, Cascadeur, Gemini | [notlar/gorsel.md](notlar/gorsel.md) |
| Zorluğa dokunmak, bot ölçümleri | [notlar/denge.md](notlar/denge.md) |
| Bir şeyin neden öyle olduğu, eski sürümler, kullanıcının bütün geri bildirimleri | [notlar/gecmis.md](notlar/gecmis.md) |
| Swarm'daki bir mekanik | [analiz.md](analiz.md), [notlar/arastirma.md](notlar/arastirma.md) |

"Bölüm 13" gibi eski numaralar duruyor: 2, 9, 12 gecmis; 3, 5-8, 11 mimari; 4 oyun; 10 denge; 13 gorsel; 14 arastirma.

**Bu dosyayı kısa tut** (20 KB'ı geçmesin): yalnızca son sürüm, süren iş, açık konular. Yeni sürüm çıkınca bir öncekinin özeti `notlar/gecmis.md`'nin başına, ölçümler `notlar/denge.md`'ye taşınır.

## 1. Proje nedir

League of Legends'ın kaldırılan **Swarm** modunun hissi, klasik MMORPG sınıflarıyla (on iki sınıf), kendi oyunumuzda. Silah kendiliğinden vurur; oyuncu hareket eder, E ve R kullanır, kart seçer, silahlarını evrimleştirir, görev yapar; 10. dakikada kral gelir. Dört harita, 1-5 kişi, Godot 4.7.2, GDScript. Kurallar görüntüden ayrı: aynı tuşlar her bilgisayarda aynı sonucu verir, ağdan yalnızca tuşlar geçer. "Swarm" yalnızca çalışma adı, yayınlanırsa değişmeli.

Kaynak: kullanıcının verdiği oynanış videosu (oyun baştan sona), adresi CLAUDE.md'de.

## 2. Şu anki durum

**Yayında olan: 0.17.0** (1 Ocak 2027). Dalgalar dağılmaz (51 sn dövüş, 9 sn nefes), canavarlar %10 güçlü, "tempo" yerine "saldırı hızı", Tab'da sayıların açıklaması. Kullanıcı yayınlanır yayınlanmaz arkadaşlarıyla oynadı; zorluk için bir şey demedi, aşağıdaki istekler geldi. Botlarla 3 zayıf oyuncu 20 turda 17 → 11 zafer, tek kişi 36'da 31 → 24.

### Süren iş: 0.18.0 (1 Ocak 2027, yayın için kullanıcının sözü bekleniyor)

İstekler: (1) oynanış videosu CLAUDE.md'ye; (2) Tab'da istenen arkadaşın yetenek efektleri kapatılabilsin, böylece Rahip gibi önemli olanlar izlenebilsin; (3) "düşman ve dost skill'leri ayırt edilemiyor": yeşil, mavi, sarı gibi renkler dostun, kırmızı gibi renkler düşmanın olsun; (4) handoff.md çok yer kaplıyorsa böl ya da özetle.

- **Yapıldı:** notlar bölündü (84 KB'lık handoff.md → bu dosya ve `notlar/`); video CLAUDE.md'de ve analiz.md'de.
- **Yapıldı (renkler):** kural `view/sides.gd` içinde: kırmızı yalnızca düşmanın. Bizim ateş altın sarısı oldu (meteor, fıçı, alev, kılıç dalgası, öfke), pembe ve kan kırmızısı efektler mavi, mor ya da sarıya döndü; kara büyücünün mor topu, kralın buzu, kemiği, kumu ve patlamaları kırmızıya. Kızıl (sınama) kulesi mor, bizim fıçı mavi, ejder ateşi sarı (modeller yeniden kuruldu). Kurallar her patlama, şimşek ve vuruşun kimin olduğunu söylüyor (`by`: oyuncu, `RunSim.FOE`, `RunSim.NOBODY`). `test_motion` renkleri denetliyor.
- **Yapıldı (arkadaşın efektleri):** Tab'da her arkadaşın kutusunda "Efektler açık / kapalı" düğmesi; tık ya da Tab basılıyken sayı (1-4). Yalnızca o ekranı değiştirir. Kapalıyken de görünenler: kahramanı, adı, canı, Rahip'in iyileştirme alanı ve Paladin'in kalesi. Seçim program kapanana kadar, aynı arkadaş aynı kahramanla oynadıkça sürer.
- **Resimlere bakınca düzeltilenler:** sarı ateş soluk ve yer kaplıyordu, koyulaştı; kırmızı uyarılar ateşin altında kalıyordu, artık üstüne çizilir; can iksiri kırmızıydı, yeşil oldu; kralların dikenleri dipten daha koyu kırmızı parlar.
- **Denendi:** bütün sınamalar (kurallar, tuşlar, ağ, sayfalar, hareket, güncelleyici), üç kişilik gerçek oda, oda dağılmadan iki tur ve Lich dövüşü (`repairs 0`, `somebody idle 0`); dört kral ve 9:30 kalabalığı resimle, eski sürümle yan yana. Derlendi (`game/build/0.18.0/`, sürüm notu aynı klasörde `surum-notu.md`); 0.17.0 kendini buna güncelledi, 1 MB indirdi. **Denenmedi:** gerçek oyuncularla, 4-5 kişiyle resimde, renk körü bir gözle.

## 3. Açık konular

**Kullanıcının kararı, dokunma:**

- **Kart duruşları:** turda 70-76 kez. Mıknatıs 4-10 ekranı art arda açar; kurulum 8:20-9:20 arası dolunca yalnızca "Şifa / +25 altın" için bile herkes durur. "Kart kalır" dedi.
- **Beş kişi kolay** (0.13.1'de ölçüldü, sonra ölçülmedi). Arkadaşlarıyla oynamadan dokunulmayacak.
- Karakter hızı ve kamera onaylı.

**İstendi, başlanmadı:** hesap (giriş ve bulutta kayıt); taslak mimari.md sonunda. **Ölçülmedi:** 0.17.0 ile Savaşçı ve Paladin tek başına, 2, 4, 5 kişi, öteki haritalar ve zorluklar. Okçu ve Suikastçı tek başına üç turun hiçbirinde krala varamadı.

**Öteden beri bilinenler:**

- Arada tek karelik takılma (en kötüsü 70-80 ms) görülebiliyor. Ekran eşitlemesi kapalıyken görülmedi, kesin nedeni bilinmiyor.
- Kamera açısı tahminle seçildi; Swarm'ın gerçek değerleri bulunamadı. Kullanıcı kamerayı beğendi.
- Oda bulma gerçek bir Tailscale paylaşımında denenmedi (yalnızca bu bilgisayarda, ayrı programlarla). Arkadaşın Windows Güvenlik Duvarı giden soruyu engellemez; oda sahibinin exe'ye verdiği izin yeni kapıları da kapsar, ama izin yeni indirilen dosya için yeniden sorulabilir.
- Farklı işlemcilerde kuralların bire bir aynı sonucu verdiği gerçek makinelerde doğrulanmadı. Fark çıkarsa düzeltme sistemi devreye girer.
- Exe imzasız: arkadaşlar SmartScreen uyarısı görür, oda kuran da Windows Güvenlik Duvarı izni görür.
- Godot 4.8 çıktı (10 Aralık 2026). 4.8.1'e kadar 4.7.2'de kalma kararı alındı. Kurulu Godot skill'leri 4.8'i hedefliyor.

## 4. Kullanıcı nasıl çalışmak istiyor

Bütün sözleri gecmis.md bölüm 9'da. En çok işe yarayanlar:

- Eksikleri ona saydırma, bir kaynağı tamamen incele; gereksiz soru sorma.
- Co-op'u gerçek insanlar gibi, birbirinden farklı oyuncularla dene; kimse boş beklememeli.
- Ekranına pencere açma; ekran dışında ya da `--headless`.
- Üç kişilik gerçek grubu botların 0,65'inden zayıf oynuyor: takım dengesine 0,35 ile de bak.
- Yayın, commit ve GitHub'a gönderme onun sözüyle. "Yayınla" dediğinde hepsi birlikte.
