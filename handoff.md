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

League of Legends'ın kaldırılan **Swarm** modunun hissi, klasik MMORPG sınıflarıyla (on sekiz sınıf), kendi oyunumuzda. Silah kendiliğinden vurur; oyuncu hareket eder, E ve R kullanır, kart seçer, silahlarını evrimleştirir, görev yapar; 10. dakikada sürü biter, kralın meydanına geçilir. Dokuz harita, 1-5 kişi, Godot 4.7.2, GDScript. Kurallar görüntüden ayrı: aynı tuşlar her bilgisayarda aynı sonucu verir, ağdan yalnızca tuşlar geçer. "Swarm" yalnızca çalışma adı, yayınlanırsa değişmeli.

Kaynak: kullanıcının verdiği oynanış videosu (oyun baştan sona), adresi CLAUDE.md'de.

## 2. Şu anki durum

**Yayında olan: 0.18.0** (1 Ocak 2027, kullanıcı "Yayınla" dedi; inen üç dosya derlemeyle aynı). Kırmızı yalnızca düşmanın, dost efektleri sarı, yeşil, mavi, mor; Tab'dan istenen arkadaşın efektleri kapatılır; notlar `notlar/` klasörüne bölündü. Zorluk 0.17.0 ile aynı, 0.17.0 ile aynı odaya giremez. Kullanıcıdan henüz izlenim yok: renkler yetti mi, sarı ateş hoşuna gitti mi, Rahip artık izlenebiliyor mu? **Denenmedi:** gerçek oyuncularla, 4-5 kişilik kalabalık resimle, renk körü bir gözle.

### Süren iş: 0.19.0, gece çalışması (2 Ocak 2027, 00:58'de başladı)

Kullanıcı uyudu: "En az 5 saat çalış, her şeye onay veriyorum, bana bir şey sorma; indir, Gemini, Blender, ne gerekiyorsa kullan." Dal: `gece-0.19`. İstedikleri:

1. Yaratıklar haritanın **dışından** doğup gelsin.
2. Haritalar kare olmasın; **en az 5 yeni** ve yaratıcı harita.
3. En sonda yaratıksız, yalnızca boss'la dövüşülen bir bölüm. **En az 5 yeni boss**, hepsinin fazları ve fazların özel şartları olsun (örnek: 3 kişiye 3 kare, herkes bir kareye girmezse ağır hasar). Kaynak: <https://www.youtube.com/watch?v=oyRD2S-QBec> (Path of Exile 2'nin bütün boss'ları).
4. Genel **can çalma** pasifi ve can çalan yetenekler.
5. <https://www.youtube.com/watch?v=GWtQVvEYWp0>'dan (LoL'ün bütün karakterleri) **en az 5 yeni kahraman**; Vladimir, Riven ve Jinx mutlaka (bizim adlarımızla).
6. En sonda oyunu ajanlarla 1, 2, 3, 4, 5 kişilik oyna, test et ve **yayınla**.

**Videolardan alınan fikirler.** Boss: sis perdesinde saklanıp geri gelme (Geonor), kenardan daralan alev (Azarian, Tor Gul), ikizler ve yere bırakılan küreler (Ekbab & Iktar), parça parça düşen zemin ve ekran boyu ışın (Zalmarath), zehirli sis (Balbala), kum fırtınasının gözü ve ateş sütunları arasında ışın (Jamanra), yer çizgileri (Zicoatl), göktaşı ve güneş ışını (Ketzull), yere işaret bırakan nişancı (Viper), dönen kırmızı ışınlar ve makineye dönüşme (Doryani). Kahraman: Vladimir, Riven, Jinx, Thresh, Zilean, Illaoi.

**Yapılanlar** (her adımda buraya eklenir):

- Videolar ve kod okundu, plan kuruldu.
- **Kurallar yazıldı ve bütün kural testleri geçti (01:20):** her haritanın bir dış çizgisi var (`Maps.SHAPES`, `Terrain.edge/keep/gates`), canavarlar çizginin dışındaki `gates` noktalarından doğar ve uzaktayken koşar (`Horde.HURRY`). 600. saniyede `RunSim._cross()` takımı kralın yerine (`Maps.THRONES`, `sim.throne`) geçirir; orada yaratık yok. `Boss` üç fazlı, `Kings.LIST` dokuz kralın hamleleri ve şartları, `Rite` (11 şart: kareler, renkler, paylaş, dağıl, siper, ruhlar, göz, taşlar, kalkan, kıpırdama, zincir), `Hazards` (halka, ışın, gölet, testere, kapanan alev). Eski kafes ve yükselen lav kalktı. Yeni yapılar: rüzgâr kapısı, fener, peri halkası, kurma kolu, çan.
- **Görünüş (commit c3e42f7, f0a45ef, 3c23e5c):** zemin kendi çizgisinde biter (`view/outline.gd`), beş yeni haritanın modelleri, zeminleri, boyalı resimleri ve kral meydanları; 35 canavar kılığı (`tools/models/kin.py`), beş kral modeli (`rulers.py`), kralın yerine geçiş perdesi, şartların ve tehlikelerin çizimi (`view/rite_view.gd`, `hazard_view.gd`), altı yeni ses. Bakma aracı: `tools/preview_throne.gd`. Harita sayfası dokuz haritalı; beş yenisi herkese açık (`Maps.open`).
- **Can çalma ve altı kahraman, kurallar (commit b17a7ab, 02:20):** pasif `drain`, silahlar `bats` ve `chalice`, güçler `thirst`, `brim`, `glutton` (`RunSim._drink`). Kahramanlar 12-17: Kan Lordu, Sürgün, Fişekçi, Fener Bekçisi, Zaman Ustası, Deniz Kâhini (`sim/blood|exile|rocket|lantern|time|sea_hero.gd`), bot, hedefler (`Progress.FREE` üçünü baştan açık verir), 8 yeni kural testi. Eski bir hata bulundu: ölen canavarın boşalan yeri eski numarasını taşıyordu, evcil yaratık hayalete saldırıyor ve odaya dönenle ayrı düşülüyordu (`_remove_dead`).
- **Altı kahramanın görünüşü bitti (02:30):** modeller `tools/models/newcomers.py`, hareketler `view/blood|exile|rocket|lantern|time|sea_motion.gd`, attıkları ve çağırdıkları `view/craft_view.gd`, 50 simge, 11 ses, kahraman sayfası 6x3. Bütün testler geçti (`test_motion` mor tonları da denetliyor).
- **Yeni haritaların hareketli parçaları (commit a09a13d):** çan sallanır, yelkovan yerden kalkar, fenerin ışığı döner; sürü duvardan atlar, boşluktan tırmanır; beş haritanın hayvanları. Resimlere bakınca bulunan hata: fener ve çan hiç çalışmıyordu (yuvarlama), düzeltildi, testi var.
- **Denge (02:50):** kralın canı 320.000, şartlar ilk fazdan başlar ve 27 saniyede bir gelir, takımda kral canı `KING_HEALTH`, darbesi `KING_DAMAGE`; bot artık geç fark edebiliyor (`lag`). Kan Lordu, Fener Bekçisi ve Deniz Kâhini güçlendi. Sayılar `notlar/denge.md`. Kızıl Katedral aydınlandı, gargoyleri açık renk oldu. Notlar ve CLAUDE.md yeni içeriğe göre güncellendi.
- **Testler (03:05):** bütün sınamalar geçti; dört kişilik 6 dakikalık oda, iki turluk oda ve 3-8 numaralı haritalarda kral dövüşü `repairs 0`, `somebody idle 0`. Dokuz haritada sürüde ve kralda alınan 198 kopya da ayrı düşmedi (kısası `test_snapshot_at_the_kings`). Dört ses dosyası hiç üretilmemişti (rüzgâr, sis düdüğü, çark, peri), üretildi, testi var.
- **Ajanlarla oyun (bitti):** beş ajan 1, 2, 3, 4 ve 5 kişiyle 5 tam tur ve 14 kral dövüşü oynadı; betik hatası yok. 03:15-07:44 arası internet kesikti, iş durdu. Buldukları ve düzeltilenler:
  - Kral (ve seçkin, goblin) saldırırken gerçekte durduğu yerden 7-11 m ötede çiziliyordu (`slash_b` hareketi ileri atılıyor); artık yerinde, testi var (`monsters_stay_where_they_are`).
  - Şartlar: Kıpırdama'da 0,35 sn, Dağılın'da 1,65 sn pay; Yükü Paylaşın'da gelmeyen de öder; Fırtınanın Gözü kralın üstünde kilitlenmez ve hakkın sayacı var; ayrı duranlar direğe zincirlenir; ok en yakın kareyi gösterir; evre şartı sersemlik bitmeden başlamaz, iki şart arası 2,5 sn; Buz Zırhı şart bedelini yutmaz; her kralın dövüş içinde iki ayrı şartı var; tutmayınca kimin yüzünden olduğu yazar; ruhların hepsi küçük haritada.
  - Rüzgâr Kapısı yalnızca üstünde duranı atar; kule ve görevler yapılara çarpmaz; yapılar ilk 20 sn uyanmaz; Kan Lordu başka düşman yoksa kraldan birden çok kez içer.
  - Kral dövüşünde efektler sakinleşir, arkadaşın dev çekiç ve baltaları seyrelir, üst üste binen adlar ayrılır, duyurunun üstüne ok yazısı gelmez; metin düzeltmeleri (koşma hızı, yelkovan, yüzde, Kanlı Ziyafet).
- **Kral yeniden ölçüldü:** Macera'da 43/45 zafer, Zor'da yarı yarıya, Kâbus'ta neredeyse hiç (notlar/denge.md). Kralın yelpaze atışı dibinde duranı bir anda öldürüyordu; 0,4 sn içinde ikinci mermi yalnızca sıyırır (%20).
- **Hız:** 0.18.0 ile aynı (notlar/gorsel.md). Ekran kilitli olduğu için pencereyle ölçülemedi.
- **Gök Adaları'nın canavarları sıcak renk oldu:** gece mavi zeminde mavi canavarlar seçilmiyordu.
- **İkinci ajan turu (bitti):** beş ajan başka harita ve kahramanlarla 5 tam tur ve 5 kral dövüşü oynadı (sekiz zafer; Katedral'de beş kişi 7:18'de, Çark Kalesi'nde tek kişi Zor'da kıyamette kaybetti). Betik hatası yok. Bulunup düzeltilenler:
  - Kareler süre bitince doluysa şart tutmuş sayılır (iki ajan 4/4 ve 5/5 iken yandı). Ruh sayacı yakalananı ve gerekeni gösterir. Taş ayağının altında çıkarsa sayılmaz. Atılma şart bedelinden kurtarmaz. Tutmayan şarttan sonra 5 sn ara.
  - Sersemleyen kralın ışınları, halkaları ve yerdeki uyarıları söner (`Boss._let_go`).
  - Evre geçişinde şartın sonucu kralın kızma duyurusunun altında kalıyordu; artık önce sonuç, sonra duyuru (`Hud.toast_next`).
  - Kule ve görevler dev yapının üstüne hiç konmaz (`free_spot` en iyi yeri tutar). Evrimleşmiş silah için "Evrimleştirir" yazmaz.
  - Yol okları koyu kenarlı, şart kutusu yarı saydam, donan kral yüzünü kaybetmez, dev baltalar küçüldü, arkadaş oku kendi adının üstüne gelmez, ateş ve zehir düz çizgiyle kesilmez, limandaki beyaz köpük tabakları koyulaştı.
  - Deniz Kâhini'nin silahı %15, R'si %20 güçlendi (üç ajanda da hasar payı %8-11'di). Yeniden ölçülmedi.
  - Dokunulmayan izlenimler: Paladin'in Yemini çok güçlü; Macera'da krallar demircili takıma kolay; Kara Şövalye çevresi (6:00-7:10) üç kişilik takımın en zor yeri; Fener Bekçisi'nin hasar payı düşük.
- **0.19.0 aday derlemesi** 0.18.0'dan kendini güncelledi (36 MB indi, 77 parça). Beş kişilik 400 saniyelik gerçek oda `repairs 0`, `somebody idle 0`.
- **Sırada:** son derleme, güncelleme denemesi, yayın.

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
