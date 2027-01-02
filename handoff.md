# Handoff: Swarm prototipi

Son güncelleme: 2 Ocak 2027. Her sohbetin başında okunacak kısa özet burası; ayrıntı konu konu `notlar/` içinde, yalnızca işine yarayanı aç. Günlük kurallar [CLAUDE.md](CLAUDE.md) içinde.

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

**Yayında olan: 0.19.0** (2 Ocak 2027, gece çalışması; kullanıcı yayınlamayı işin sonuna baştan koymuştu). Yayındaki 0.18.0 kendini gerçek GitHub'dan 90 saniyede buna güncelledi (36 MB). 0.18.0 ile aynı odaya giremez. Kullanıcıdan henüz izlenim yok.

Kullanıcı uyumadan önce istedi ("En az 5 saat çalış, her şeye onay veriyorum, bana bir şey sorma"); iş 00:58-08:35 arası sürdü, 03:15-07:44 arası internet kesikti ve durdu. İstekler, hepsi yapıldı:

1. Yaratıklar haritanın **dışından** doğup gelsin.
2. Haritalar kare olmasın; **en az 5 yeni** ve yaratıcı harita.
3. En sonda yaratıksız, yalnızca boss'la dövüşülen bir bölüm. **En az 5 yeni boss**, hepsinin fazları ve fazların özel şartları olsun (örnek: 3 kişiye 3 kare, herkes bir kareye girmezse ağır hasar). Kaynak: <https://www.youtube.com/watch?v=oyRD2S-QBec> (Path of Exile 2'nin bütün boss'ları).
4. Genel **can çalma** pasifi ve can çalan yetenekler.
5. <https://www.youtube.com/watch?v=GWtQVvEYWp0>'dan (LoL'ün bütün karakterleri) **en az 5 yeni kahraman**; Vladimir, Riven ve Jinx mutlaka (bizim adlarımızla).
6. En sonda oyunu ajanlarla 1, 2, 3, 4, 5 kişilik oyna, test et ve **yayınla**.

**Videolardan alınan fikirler.** Boss: sis perdesinde saklanıp geri gelme (Geonor), kenardan daralan alev (Azarian, Tor Gul), ikizler ve yere bırakılan küreler (Ekbab & Iktar), parça parça düşen zemin ve ekran boyu ışın (Zalmarath), zehirli sis (Balbala), kum fırtınasının gözü ve ateş sütunları arasında ışın (Jamanra), yer çizgileri (Zicoatl), göktaşı ve güneş ışını (Ketzull), yere işaret bırakan nişancı (Viper), dönen kırmızı ışınlar ve makineye dönüşme (Doryani). Kahraman: Vladimir, Riven, Jinx, Thresh, Zilean, Illaoi.

**Ne nerede:** harita çizgileri `Maps.SHAPES`; son bölüm `RunSim._cross`, `Maps.THRONES`; krallar `data/kings.gd`, `sim/boss.gd`; şartlar `sim/rite.gd`; yerdeki tehlikeler `sim/hazards.gd`; dev yapılar `sim/structure.gd`; can çalma `RunSim._drink`; yeni kahramanlar `sim/blood|exile|rocket|lantern|time|sea_hero.gd`. Ayrıntı notlar/oyun.md, ölçümler notlar/denge.md.

**Ajanların bulduğu ve düzeltilenler:**

- **Ajanlarla oyun (bitti):** beş ajan 1, 2, 3, 4 ve 5 kişiyle 5 tam tur ve 14 kral dövüşü oynadı; betik hatası yok. 03:15-07:44 arası internet kesikti, iş durdu. Buldukları ve düzeltilenler:
  - Kral (ve seçkin, goblin) saldırırken gerçekte durduğu yerden 7-11 m ötede çiziliyordu (`slash_b` hareketi ileri atılıyor); artık yerinde, testi var (`monsters_stay_where_they_are`).
  - Şartlar: Kıpırdama'da 0,35 sn, Dağılın'da 1,65 sn pay; Yükü Paylaşın'da gelmeyen de öder; Fırtınanın Gözü kralın üstünde kilitlenmez ve hakkın sayacı var; ayrı duranlar direğe zincirlenir; ok en yakın kareyi gösterir; evre şartı sersemlik bitmeden başlamaz, iki şart arası 2,5 sn; Buz Zırhı şart bedelini yutmaz; her kralın dövüş içinde iki ayrı şartı var; tutmayınca kimin yüzünden olduğu yazar; ruhların hepsi küçük haritada.
  - Rüzgâr Kapısı yalnızca üstünde duranı atar; kule ve görevler yapılara çarpmaz; yapılar ilk 20 sn uyanmaz; Kan Lordu başka düşman yoksa kraldan birden çok kez içer.
  - Kral dövüşünde efektler sakinleşir, arkadaşın dev çekiç ve baltaları seyrelir, üst üste binen adlar ayrılır, duyurunun üstüne ok yazısı gelmez; metin düzeltmeleri (koşma hızı, yelkovan, yüzde, Kanlı Ziyafet).
- **İkinci ajan turu (bitti):** beş ajan başka harita ve kahramanlarla 5 tam tur ve 5 kral dövüşü oynadı (sekiz zafer; Katedral'de beş kişi 7:18'de, Çark Kalesi'nde tek kişi Zor'da kıyamette kaybetti). Betik hatası yok. Bulunup düzeltilenler:
  - Kareler süre bitince doluysa şart tutmuş sayılır (iki ajan 4/4 ve 5/5 iken yandı). Ruh sayacı yakalananı ve gerekeni gösterir. Taş ayağının altında çıkarsa sayılmaz. Atılma şart bedelinden kurtarmaz. Tutmayan şarttan sonra 5 sn ara.
  - Sersemleyen kralın ışınları, halkaları ve yerdeki uyarıları söner (`Boss._let_go`).
  - Evre geçişinde şartın sonucu kralın kızma duyurusunun altında kalıyordu; artık önce sonuç, sonra duyuru (`Hud.toast_next`).
  - Kule ve görevler dev yapının üstüne hiç konmaz (`free_spot` en iyi yeri tutar). Evrimleşmiş silah için "Evrimleştirir" yazmaz.
  - Yol okları koyu kenarlı, şart kutusu yarı saydam, donan kral yüzünü kaybetmez, dev baltalar küçüldü, arkadaş oku kendi adının üstüne gelmez, ateş ve zehir düz çizgiyle kesilmez, limandaki beyaz köpük tabakları koyulaştı.
  - Deniz Kâhini'nin silahı %15, R'si %20 güçlendi (üç ajanda da hasar payı %8-11'di). Tek başına 16 turda 6 zafer.
  - Dokunulmayan izlenimler: Paladin'in Yemini çok güçlü; Macera'da krallar demircili takıma kolay; Kara Şövalye çevresi (6:00-7:10) üç kişilik takımın en zor yeri; Fener Bekçisi'nin hasar payı düşük.

**Denenmedi:** gerçek oyuncularla; pencereyle kare süresi (ekran kilitliydi, başka yolla ölçülünce 0.18.0 ile aynı); tam turlarda Zor ve Kâbus. Yayınlanan kurallarla krallar yeniden ölçüldü: Macera'da 43/45 zafer (notlar/denge.md).

**Kullanıcıya sorulacak:** kral zor mu kolay mı (botlarla Macera'da kolay, Kâbus'ta neredeyse geçilmez), yeni haritalardan hangisi hoşuna gitti, şartlar ilk görüşte anlaşıldı mı.

### Süren iş

**Haritalar tek parça (2 Ocak 2027, sürüyor).** İstek: "Bunları da düzelt sonra yayınla: 1. Haritalar tek parça olsun, koridor falan olmasın. 2. Yaratıklar haritanın ortasındaki uçurumdan çıkıyor, onu kaldır. Haritanın sınırları dışından gelsinler." Yani bitince 0.20.0 yayınlanacak (izin bu cümlede).
- Ölçüldü (0.19.0 haritaları): Çöl'de 5, Mahzen'de 4, Adalar'da 5, Liman'da 2, Orman'da 6, Çarklar'da 6, Katedral'de 4 delik var; yaratıklar 3 m'den geniş olanlardan da çıkıyordu. Avlu zaten temiz.
- **Yapıldı:** yeni `Maps.SHAPES` (dokuzu da tek açık alan), `HOLE` desteği kalktı, Çark Kalesi'nin ortasına kadran (`Arena._dial`), gül avlusu ve bir can çeşmesi içeri alındı, "Gök Adaları" artık "Gök Adası", yazılar düzeldi, goblin akını da kenarın dışında başlar (`Terrain.beyond`). Yeni sınama `one_open_ground`: 24 m'lik top her yere yuvarlanmalı; eski Adalar'ı yakaladı. Resimlere bakıldı.
- **Yapıldı:** bütün testler geçti; 4-8'in seçim resimleri yenilendi (`art/gemini/map_*_open.png`); commit atıldı; exe derlendi ve 0.19.0 kendini buna güncelledi; sürüm notu `game/build/0.20.0/surum-notu.md` (`@@BOYUT@@` yerine inen boyut yazılacak); 0.19.0 özeti gecmis.md'ye kopyalandı.
- **Yapıldı:** resim değişikliğinden sonra bütün testler yine geçti; oyun içinden Gök Adası, Çark Kalesi ve Katedral resimlerine bakıldı.
- **Yapıldı:** denge eski ve yeni haritalarla karşılaştırıldı: 96 turda 58 ve 60 zafer, zorluk aynı (notlar/denge.md).
- **Kaldı:** gerçek oda (`MAP=4, 7, 8`, 11:58'de başladı), yayın, notlar.

**0.20.0 `main`'de ve derlendi, yayınlanmadı** (2 Ocak 2027). Yayını kullanıcı söyleyecek; GitHub'a da gönderilmedi. Yayın için üç dosya hazır: `game/build/SwarmPrototype.exe`, `version.json`, `pieces.bin`. Yayındaki 0.19.0 kendini bu dosyalara güncelledi (`tests/update.sh`, kendi sunucusuyla: `same file: yes`). 0.19.0 ile aynı odaya giremez.

1. **Geri itme.** İstek: "oyuna knock back (geri itme) özelliği eklemek istiyorum. Bunu ayrı bir dalda deneyelim, beğenirsem ana oyuna ekleriz. Önce hayalet çanı yeteneğinde deneyelim"; geri itilen bir daha itilmesin, boss'lar itilmesin. Videoları: <https://www.youtube.com/watch?v=d8KC9ET57KE>, <https://www.youtube.com/watch?v=T6SSiotMF6c>. Kıyamet Çanı'na yapıldı (oyunda "Hayalet Çanı" yok), kullanıcı oynadı: **"beğendim ana oyuna ekle"**. `geri-itme` dalı birleştirildi. Nasıl çalıştığı notlar/oyun.md, görüntüsü notlar/gorsel.md, ölçümü notlar/denge.md.
   - Denendi: bütün testler; dört kişilik gerçek oda, herkeste 7 saniyede bir çalan çanla (`repairs 0`); kare süresi aynı; denge 0.19.0 ile yan yana (fark rastlantıdan küçük).
2. **Bekleme süresi resmin üstünde.** İstek: "Yeteneklerin cooldown süresi de üstünde yazsın." Silahların resmi kararıyor ve ortasında kalan saniye yazıyor (`Look.weapon`, `Look.pause_left`); kademe köşeye, altın renge geçti. Hakkı birikebilen E'lerde (Keşiş, Sürgün) ve Tab'da arkadaşların E ve R'sinde de yazıyor. 2 saniyeden sık vuran silahlarda sayı yok, sürekli yanıp sönerdi (`Look.SLOW`).
   - Bu arada düzelen iki eski hata: Zaman Kırığı gücüyle E ve R'nin yazdığı süre %35 uzundu (`PlayerState.recovery()`); Tab'daki Evrimler listesinde son satır (Bilgelik) alttaki kutunun arkasındaydı.
   - Denendi: bütün testler (yeni: `test_layout` `_cooldowns`), resimlere bakıldı, üç kişilik gerçek oda.

**Denenmedi:** gerçek arkadaşlarla; dalganın ve düşmenin sesi kulakla dinlenmedi (var olan `quake` ve `thud`).

**Sırada olabilir (kullanıcı istemedi):** savurmayı başka yeteneklere vermek; sık vuran birine verilirse denge yeniden ölçülmeli.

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
