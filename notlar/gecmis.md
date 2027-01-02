# Geçmiş: sürümler, geri bildirimler, düzeltilen hatalar

Eskiden handoff.md'deydi. Bir kararın nedeni ya da eski bir sürümde ne olduğu gerekince bak. Yeni sürüm çıkınca bir öncekinin handoff.md'deki özeti buraya, en başa taşınır.

## 2. Sürümler

Hepsinin tek satırlık listesi aşağıda, "Sohbetlerde yapılanlar" tablosunda.

**0.17.0'a kadar (1 Ocak 2027).** Aynı gün önce 0.16.0, 0.15.0, 0.14.0 ve 0.13.1 (yedi hata düzeltmesi), ondan önce 0.13.0 çıktı: kullanıcı uyurken yapılan gece çalışması (görsel, animasyon, harita, üç yeni sınıf), yetenek bilgi kutusu ve kendini güncelleme. Kullanıcı geceyi denedi: "denedim ve beğendim, mainle birleştir"; sonra "Yayınla" dedi. 0.13.1'i aynı akşam arkadaşlarıyla oynadı; Arkadaşlarıyla oynamayı sürdürdü (bilgisayarındaki oyun 0.14.0'a güncellenmişti), altı istek çıktı; 0.15.0 onlar. Onu da oynadı, üç istek daha geldi; 0.16.0 onlar.

- **0.21.0** (2 Ocak 2027; yayın isteğin içindeydi: "En son bütün işin bittiğinde ajanlar ile oyunu 1,2,3,4,5 kişilik oyna ve oyunu test et ve yayınla"). Yayındaki 0.20.0 kendini gerçek GitHub'dan 27 saniyede buna güncelledi (3 MB). 0.20.0 ile aynı odaya giremez. Taşlar için kullanıcıdan izlenim gelmedi; sonraki isteği vuruş hissi oldu (0.22.0).

  **İstek:** "Savaşçı'yı da Büyücü'yü de aldığımda hemen hemen aynı skilleri alıp aynı pasiflerle birleştiriyoruz, sıkıcı." Boss'lardan düşen taşlar envantere gelsin, turdan önce E ve R'ye üçer taş takılsın, 20 farklı taş olsun; seçim ekranı kahramanın ayrıntılarını, artılarını ve eksilerini göstersin; yetenek hasarı ve fiziksel hasar ayrı olsun. Kaynak: <https://www.youtube.com/watch?v=InrwbwqMMz4>, <https://shapeofdreams.web.app/>.

  1. **Taşlar** (`data/stones.gd`, `sim/sockets.gd`, `view/stone_view.gd`): yirmi taş, üç kademe (1, 3, 6 kopya), R'de E'dekinden güçlü. Kara Şövalye 1, kralın her faz geçişi 1, ölümü 1-3 (zorluğa göre), devler %14-24 ihtimalle taş düşürür; herkes kendi taşını alır. Kayıt ayrı dosyada (`progress_stones.cfg`): sayılar ve kahraman başına üç dizilim. Ağda `Perks.pack`'in sonuna eklenir. Her taş ne kazandırdığını Tab'da ve sonuç ekranında söyler.
  2. **Hasar türleri:** her silahın, E'nin, R'nin türü sabit (`Arsenal.type()`). Fiziksel: Okçu, Savaşçı, Suikastçı, Barbar, Paladin, Keşiş, Sürgün, Fişekçi, Fener Bekçisi; kalan dokuzu yetenek. `Kudret` yalnızca fiziksel, yeni pasif `Büyü Gücü` yalnızca yetenek hasarı; Demirci ve kadim güçler ikisine de işler.
  3. **Sınıf özellikleri** (`data/traits.gd`): artılar, eksiler, iki yatkın silah, üç yatkın pasif. Koşma hızına dokunulmadı.
  4. **Çeşitlilik:** taş bir silahı 4, bir pasifi 2,5 kat sık getirir (`Stones.CALLS`); kartlar kahramanın türüne yaslanır; "Öner" her sınıfa kendine göre taş verir.
  5. **Kahraman sayfası** baştan yazıldı (`ui/heroes_page.gd`): yüzler, sayılar, artı ve eksiler, canlı sahne, yetenekler, taş envanteri.
  6. **Bu arada düzelen eskiler:** Barbar'ın inişi iki kez vuruyordu (artık bir kez, iki katı); Kan Sınaması ilk öldürmeden sayar; Ejderha Balistası %14 zayıfladı, hiç iş görmeyen altı silah güçlendi.

  **Denendi:** ajanlar iki turda 1, 2, 3, 4 ve 5 kişiyle elle oynadı, bulduklarını başka ajanlar denetledi, gerçek çıkanlar sınamalarıyla düzeltildi; iki kod incelemesi; bütün testler; taşlarla gerçek odalar (5 kişi 5:46, 4 kişi 4:17, 2 kişi 5:00, kral dövüşü 3 kişi, oda dağılmadan iki tur 3 ve 4 kişi), hepsinde `repairs 0`, `somebody idle 0`; derlenmiş oyunla oda; yeni ekranların resimleri; 0.20.0'dan kendini güncelleme. Denge notlar/denge.md'nin başında: tek kişi taşsız %89, I. kademe %93, III. kademe %98; takım (0,35) taşsız %69, taşlı %90.
  **Denenmedi:** gerçek oyuncularla; dört yeni ses kulakla; zayıf bilgisayarda.

  **Bilinen:** ölçüm turlarından biri (4 kişi) sonuç yazmadan kapandı, altı tekrarında olmadı, nedeni bulunamadı. Pasifler sınıflar arasında hâlâ silahlardan daha çok benziyor. Yirmi taştan yalnızca altısı, çağırdığı silahın evrimi için gereken pasifi de çağırır.

  **Kullanıcıya sorulacak:** taşlarla turlar gerçekten farklılaştı mı; altı taşla oyun fazla mı kolay (öyleyse önce taşların payı kısılır); hangi taşlar işe yaramıyor; 0.19.0 ve 0.20.0'dan kalan: krallar zor mu, şartlar ilk görüşte anlaşıldı mı, haritalar istediği gibi mi.

- **`index.html` incelendi** (2 Ocak 2027, 0.22.0'dan önce, kullanıcı kök klasöre koydu, "incele" dedi; oyunda hiçbir şey değişmedi, dosya depoya eklenmedi). Vuruş ve karakter hissi rehberi: terimler, 47 video, 18 sınıfa hareket önerisi, beş adımlık yapım sırası. Koda dayanan iddiaları denetlendi, çoğu doğru: vuruş donması yok, canavar hep kendi sırtına eğilir, öldüren darbe cesedi itmez, isabet ve ölüm sesi birer tane, yakın dövüşün sıradan vuruşunda sarsıntı yok. Yapılacaksa bilinmesi gerekenler:
  - "18 sınıf da aynı" abartı: bacaklar, oturma (32) ve dönüş (18) ortak, ama on iki sınıfın gövdesi elle yazılmış. En çok benzeyenler Büyücü = Rahip (aynı sınıf dosyası) ve Savaşçı = Barbar = Suikastçı (aynı iki klip, kendi duruşları yok); Sürgün'ün yalnızca savurması ortak. Tablodaki önerilerin bir kısmı (Nekromant, Şaman, Ozan, Fişekçi, Fener Bekçisi) zaten var.
  - Yönlü tepki ve ölüm için sayfanın dediği yetmez: `hits` ve `deaths` hangi silahın ve hangi yönden vurduğunu taşımaz. Doğru yön `Horde.damage`'ın `push`'undadır; vuranın yerinden bulunan yön meteor, sekme ve golemde yanlış çıkar. Canavarın 20 sayısının hepsi dolu, yön bir yere sıkıştırılmalı.
  - Kahramanın donması `HeroMotion.shot`'tan yapılabilir, kurallara dokunmaz. Barbar III. kademede 0,56 sn'de bir vurur, saldırı hızıyla daha da sık: 4 kare ona uzun gelebilir.

- **0.20.0** (2 Ocak 2027; "Bunları da düzelt sonra yayınla"). Yayındaki 0.19.0 kendini gerçek GitHub'dan 18 saniyede buna güncelledi (7 MB). 0.19.0 ile aynı odaya giremez. İlk izlenimi: oyun bir süre sonra kendini tekrar ediyor, her sınıfla aynı silahlar ve pasifler alınıyor (0.21.0'daki taşlar bunun için). Haritalar, geri itme ve krallar için bir şey demedi.

  1. **Haritalar tek parça.** İstek: "Haritalar tek parça olsun, koridor falan olmasın. Yaratıklar haritanın ortasındaki uçurumdan çıkıyor, onu kaldır. Haritanın sınırları dışından gelsinler." Eskiden Avlu dışında her haritada 2-6 delik vardı ve 3 m'den genişlerinden yaratık çıkıyordu.
     - Yeni `Maps.SHAPES` (dokuzu da tek açık alan), delik desteği kalktı (`Maps.HOLE`, `Outline.holes`, shader'lardaki delik kanalı). Çark Kalesi'nin ortasına kadran (`Arena._dial`); gül avlusu ve bir can çeşmesi içeri alındı; "Gök Adaları" artık "Gök Adası"; goblin akını da kenarın dışında başlar (`Terrain.beyond`). 4-8'in seçim resmi Gemini'de yeniden yapıldı (`art/gemini/map_*_open.png`).
     - Sınaması `one_open_ground`: 24 m'lik top (kral meydanlarında 16 m) her yere yuvarlanmalı. Eski Adalar'ı yakaladı.
     - Zorluk aynı: 96 turda eskiyle 58, yeniyle 60 zafer.
  2. **Geri itme.** Kıyamet Çanı sürüyü savurur; her düşman ömründe bir kez, boss'lar hiç. Ayrı dalda denendi: "beğendim ana oyuna ekle". Nasıl çalıştığı notlar/oyun.md, görüntüsü notlar/gorsel.md, ölçümü notlar/denge.md. Videoları: <https://www.youtube.com/watch?v=d8KC9ET57KE>, <https://www.youtube.com/watch?v=T6SSiotMF6c>.
  3. **Bekleme süresi resmin üstünde** (`Look.weapon`, `Look.pause_left`): silahlar, E, R, Tab'da arkadaşların E ve R'si. 2 saniyeden sık vuran silahta sayı yok (`Look.SLOW`). Bu arada düzelen eski hatalar: Zaman Kırığı gücüyle yazan süre %35 uzundu (`PlayerState.recovery()`); Tab'daki Evrimler listesinin son satırı örtülüyordu.

  **Denendi:** bütün testler; dört gerçek oda (Gök Adası 3 kişi iki kez, biri 6:06'ya, iki sınamayı da geçerek; Çark Kalesi 4 kişi 4:59; Katedral 2 kişi, 3:08'de yenildi) ve Çark Kalesi'nin kral dövüşü (3 kişi), hepsinde `repairs 0`, `somebody idle 0`; haritaların ve kenardan gelen sürünün resimleri; 0.19.0'dan kendini güncelleme. **Denenmedi:** gerçek oyuncularla; yeni haritalarda 5 kişi; yeni haritalarda kare süresi tek başına; savurmanın sesi kulakla (var olan `quake` ve `thud`).

  **Kullanıcıya sorulacak:** kral zor mu kolay mı (botlarla Macera'da kolay, Kâbus'ta neredeyse geçilmez), şartlar ilk görüşte anlaşıldı mı, haritalar artık istediği gibi mi.

  **Sırada olabilir (kullanıcı istemedi):** savurmayı başka yeteneklere vermek; sık vuran birine verilirse denge yeniden ölçülmeli.

- **0.19.0** (2 Ocak 2027, gece çalışması; kullanıcı yayınlamayı işin sonuna baştan koymuştu). Yayındaki 0.18.0 kendini gerçek GitHub'dan 90 saniyede buna güncelledi (36 MB). 0.18.0 ile aynı odaya giremez. İlk izlenimi: haritalar tek parça olsun, yaratıklar ortadaki uçurumdan çıkmasın (0.20.0'da yapıldı).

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

- **0.18.0** (1 Ocak 2027). Arkadaşlarıyla 0.17.0'ı oynadıktan sonraki dört istek.
  - **Yapıldı:** notlar bölündü (84 KB'lık handoff.md → bu dosya ve `notlar/`); video CLAUDE.md'de ve analiz.md'de.
  - **Yapıldı (renkler):** kural `view/sides.gd` içinde: kırmızı yalnızca düşmanın. Bizim ateş altın sarısı oldu (meteor, fıçı, alev, kılıç dalgası, öfke), pembe ve kan kırmızısı efektler mavi, mor ya da sarıya döndü; kara büyücünün mor topu, kralın buzu, kemiği, kumu ve patlamaları kırmızıya. Kızıl (sınama) kulesi mor, bizim fıçı mavi, ejder ateşi sarı (modeller yeniden kuruldu). Kurallar her patlama, şimşek ve vuruşun kimin olduğunu söylüyor (`by`: oyuncu, `RunSim.FOE`, `RunSim.NOBODY`). `test_motion` renkleri denetliyor.
  - **Yapıldı (arkadaşın efektleri):** Tab'da her arkadaşın kutusunda "Efektler açık / kapalı" düğmesi; tık ya da Tab basılıyken sayı (1-4). Yalnızca o ekranı değiştirir. Kapalıyken de görünenler: kahramanı, adı, canı, Rahip'in iyileştirme alanı ve Paladin'in kalesi. Seçim program kapanana kadar, aynı arkadaş aynı kahramanla oynadıkça sürer.
  - **Resimlere bakınca düzeltilenler:** sarı ateş soluk ve yer kaplıyordu, koyulaştı; kırmızı uyarılar ateşin altında kalıyordu, artık üstüne çizilir; can iksiri kırmızıydı, yeşil oldu; kralların dikenleri dipten daha koyu kırmızı parlar.
  - **Denendi:** bütün sınamalar (kurallar, tuşlar, ağ, sayfalar, hareket, güncelleyici), üç kişilik gerçek oda, oda dağılmadan iki tur ve Lich dövüşü (`repairs 0`, `somebody idle 0`); dört kral ve 9:30 kalabalığı resimle, eski sürümle yan yana. Derlendi (`game/build/0.18.0/`, sürüm notu aynı klasörde `surum-notu.md`); 0.17.0 kendini buna güncelledi, 1 MB indirdi. **Denenmedi:** gerçek oyuncularla, 4-5 kişiyle resimde, renk körü bir gözle.
- **0.17.0** (1 Ocak 2027, kullanıcı "yayınla oynayacağız bekliyoruz" dedi). Kurallar değişti, 0.16.0 ile aynı odaya giremez. İstekler: her adım handoff'a yazılsın (CLAUDE.md'ye yazıldı); "tempo ne, arkadaşlarım anlamadı"; dalgalar dağılmasın, savaşmaya devam etsinler; 51 sn savaş, 9 sn nefes; canavarların canı ve atağı %10 artsın.
  - **"Tempo" sözü kalktı**, yerine "saldırı hızı" (aynı sayı, `p.haste`): silahların ne sık vurduğu, E ve R'nin ne çabuk dolduğu; koşmayı etkilemez. Tab'daki "Hız" satırı da "Saldırı hızı" oldu. Tab'da kendi sayılarının üstüne gelince her birinin ne olduğu yazar (`BuildPanel.NUMBERS`).
  - **Dalgalar dağılmaz:** nefeste yenisi doğmaz, kalanlar dövüşmeye devam eder. Kaçış kodu (`Horde.routed`, `vanish`) silindi; duyurunun yapıldığını `RunSim.calm` tutar. `Waves.FIGHT` 51, nefes 9 sn.
  - **Canavarlar %10 güçlü**, krallar dahil, üç zorlukta da: `Difficulty.HEALTH` 0,9 → 0,99 (Zor 1,485, Kâbus 2,178), `BLOWS` 0,9 → 0,99. Lav ve sınama çemberleri aynı.
  - Testler geçti (`test_net`'te bir hata çıktı: oyunda değil testteydi; `room_outlives_the_run` arkadaşlar 8 kare geriden gelirken iyileştirmeyi kesiyordu, artık önce yetişmelerini bekliyor). Gerçek oda ve çölde kral dövüşü `repairs 0`. Tab, kartlar ve nefes resimlerine ekran dışında bakıldı.
  - `game/build/0.17.0/` derlendi, yayın dosyaları hazır; 0.16.0 kopyası kendini buna güncelledi (0,6 MB).
  - Yayından sonra 0.16.0 kopyası gerçek GitHub'dan 10 saniyede 0.17.0 oldu. Denge sayıları bölüm 10'da.
  - **Denenmedi:** gerçek kişilerle oynamak; Savaşçı ve Paladin tek başına 0,35 ile (ölçüm, kullanıcı oynarken bilgisayarı yormasın diye durduruldu); 2, 4, 5 kişi; öteki haritalar ve zorluklar.
- **0.16.0** (1 Ocak 2027, kullanıcı istekle birlikte "değişiklikler bitince yeni sürümü yayınla" dedi). Kurallar değişti, 0.15.0 ile aynı odaya giremez.
  - **Rahip'in E'si onunla yürür** (`RunSim._tick_zones`), düşerse düştüğü yerde kalır.
  - **Dalgalar** (`data/waves.gd`: `WAVE`, `FIGHT`, `resting()`, `number()`): her dakika bir dalga, 42 sn dövüş, 18 sn nefes. Nefeste sıradan canavarlar kaçar (`Horde.routed`, 1,8 kat hızlı, vurmazlar), gözden uzaklaşınca silinir, yenisi doğmaz. Devler (seçkin, şövalye) kaçmaz. Başlamış bir sınama nefesi bozar, sürü geri gelir (`RunSim.resting()`). Kral varken kimse kaçmaz ama yardımcıları da aynı aralıkla gelir. Saatin altında on ışık (`Hud._waves`), nefeste yeşil "Nefes al · yeni dalga 00:12", duyurular, Komutan'ın sözü, iki ses (`surge`, `relief`). Lanet kulelerinden 7:50'deki nefese denk geldiği için 8:01'e alındı.
  - **Sakin efektler:** aşağıda "Efektler" bölümünde.
  - **Kendi kahramanın belli:** ayağında her şeyin üstüne çizilen yarım halka ve baktığı yönü gösteren uç (`self_mark.gdshader`), başının üstünde kalabalıkta beliren ok, beyaz çerçeveli ve en üste çizilen can barı, çevresinde açıklık. Arkadaşların mermileri, çekiçleri ve alanları daha küçük ve soluk.
  - **Fare:** tur sırasında işaretçi büyük, siyah kenarlı beyaz bir hedef (`ui/pointer.gd`, ekran boyunun %5'i). Menülerde, kartlarda, Tab'da ve duraklatmada bildiğimiz ok.
  - Denendi: `test_sim` 533, `test_layout` 3144, `test_net` 53, `test_motion` 49, `test_update` 59 denetim ve `test_input`; üç programlı gerçek oda, aynı odada iki tur ve Mahzen'de kral dövüşü: `repairs 0`, `somebody idle 0`. Resimlere ekran dışında bakıldı. **Denenmedi:** gerçek kişilerle oynamak; büyük işaretçi gerçek ekranda (resme çıkmaz, yalnızca kendi resmine bakıldı).
  - 0.15.0 kopyası kendini 0.16.0'a güncelledi (1 MB), yayından sonra gerçek GitHub'dan da (18 sn). Önce ve sonra resmi: `art/shots/0.16.0_once_sonra.jpg`.
  - Dosyalar `game/build/0.16.0/` içinde; `game/build/SwarmPrototype.exe` eski kaldı, açılınca kendini günceller.
- **0.15.0** (1 Ocak 2027, kullanıcı "Yayınla" dedi). Kurallar değişti, 0.14.0 ile aynı odaya giremez.
  - **Düşen, düştüğü yerde kalkar** (`RunSim._tick_downed`). Tek istisna: lavın içindeyse bir arkadaşının yanında.
  - **Rahip'in E'si** kendi çevresinde açılır; bot da ona göre kullanır.
  - **Yeşil "+34"** (`ui/hud.gd`, `_gather_mends`, `_mend_numbers`; kaynağı `p.mended`): her oyuncunun can barının sağında yükselir. Canın %10'u ve üstü hemen, azı saniyede bir toplanıp yazılır; 3'ten azı (sıradan yenilenme) yazılmaz. İksir ve çiçeğin eski yeşil yazısı bunun yerine kalktı.
  - **Savaşçı:** Kalkan Hücumu 4 saniyelik kalkan verir (canın %14-25'i + zırh başına 4), Meydan Okuma darbelerin %60'ını keser (%40'tı) ve 5 saniye boyunca canavarlara 12 m daha yakınmış gibi görünür; krallar ve devler de ona nişan alır (`RunSim.prey`, `Horde.tick` `lures`).
  - **Bütün yaratıklar %10 zayıf**, üç zorlukta da, krallar dahil: can `Difficulty.HEALTH`, vuruş `Difficulty.BLOWS`. Lav ve sınama çemberleri canın payı olduğu için aynı.
  - **Çıkarken soru** (`ui/ask.gd`, `main.gd::_ask_quit`): lobideki çarpı, pencerenin çarpısı ve Alt+F4. Oda sahibine odanın kapanacağını, tur sürerken turun yarıda kalacağını da söyler. Pencereyi ikinci kez kapatan gerçekten çıkar.
  - Denendi: `test_sim` 497, `test_layout` 3084, `test_net` 53, `test_motion` 47, `test_update` 59 denetim ve `test_input`; üç programlı gerçek oda iki kez `repairs 0`, `somebody idle 0`; 0.14.0 kopyası kendini 0.15.0'a güncelledi (0,8 MB), yayından sonra gerçek GitHub'dan da (17 sn; `bot` ile denerken `update=https://github.com/gsahin96/swarm-prototype/releases` verilmeli, yoksa güncelleme aramaz). Resimlere bakıldı. **Denenmedi:** gerçek kişilerle oynamak.
  - Dosyalar `game/build/0.15.0/` içinde (exe, `version.json`, `pieces.bin`); `game/build/SwarmPrototype.exe` 0.14.0 kaldı, açılınca kendini günceller.
- **0.14.0** (1 Ocak 2027, kullanıcı "Bak ve yayınla" dedi). Kullanıcı ve arkadaşları 0.13.1'i oynarken üç şey istedi, üçü de yapıldı. Kurallar (`sim/`, `data/`) değişmedi, denge aynı.
  - **Geçmiş** (`ui/past.gd`, `ui/past_page.gd`): lobide Hedefler ve Demirci'nin altında. Son 100 tur: sonuç, harita, zorluk, kimler, süre, hasar, öldürme, tarih; Hepsi / Zaferler / Birlikte. Tıklayınca o turun sonuç ekranı hasar ve savunma dökümüyle açılır. 1 dakikadan uzun süren ve yarıda bırakılan tur "Yarıda kaldı" diye yazılır, sonradan biterse o satırın yerine biten geçer. Her bilgisayar kendi turlarını `progress_runs.cfg` içinde saklar (100 tur, 5 kişi: yaklaşık 330 KB); 0.14.0'dan önceki turlar yok.
  - **Düşünce arkadaşını izleme** (`RunView.eye()`, `watch_next()`): sol tık sıradaki ayakta arkadaşa geçer, sağ tık kendine döner. Kalkmaya 1 saniye kala kamera kendiliğinden döner; izlenen de düşerse sıradakine geçer. İzlerken renkler geri gelir, sesler oradan duyulur, geri sayım aşağıda küçük durur.
  - **Tab'da arkadaşların E ve R'si**: kademesi, bekleme gölgesi, üstüne gelince açıklaması. Aynı ekranda kadim güçler artık kral barının altına iner, arkadaş okları Tab kutularının ve "Evrim hazır" yazısının üstüne binmez (kullanıcının ekran görüntüsünde görüldü). "Düştün" yazısı da barların altına iner; iki bar varken üstlerine biniyordu, gerçek resimde görüldü.
  - Denendi: `test_layout` 3075, `test_sim` 482, `test_net` 53, `test_motion` 47 denetim, `test_input`; üç programlı gerçek oda 1 dakika `repairs 0`. Yeni ekranlara gerçek resimde bakıldı; 0.13.1'den güncelleme geçti (602 KB indi), yayından sonra gerçek GitHub'dan da. **Denenmedi:** gerçek kişilerle oynamak.
  - Yayın dosyaları `game/build/0.14.0/` içinden gitti, çünkü kullanıcının oyunu açıktı ve `game/build/SwarmPrototype.exe` 0.13.1 kaldı; açılınca kendini günceller.
- **Elle oynanan deneme (1 Ocak 2027):** beş alt ajan oyunu 1-5 kişiyle oynadı, bulunan yedi hata 0.13.1'de düzeltildi; liste ve duran konular bölüm 12'de. Araç: `tests/play.sh`.
- **0.13.1** (1 Ocak 2027, kullanıcı "Yayınla" dedi). Yedi hata düzeltildi (bölüm 12). Kurallar değişti, 0.13.0 ile aynı odaya giremez; arkadaşların oyunu kendini günceller. Denendi: `test_sim` 482, `test_layout` 2454, `test_net` 53, `test_motion` 47, `test_update` 59 denetim ve `test_input` geçti; dört ve üç kişilik gerçek odalar altışar dakika (sınamalar ve şövalye dahil) ve lavlı haritada beş kişilik kral dövüşü `repairs 0`, `somebody idle 0`; yayındaki exe kendini 0.13.1'e güncelledi (0,8 MB). Değişen ekranlara resimde bakıldı. Gerçek kişilerle denenmedi.
- **Bilgi kutusu** (`ui/tip.gd`). Kullanıcı sonuç ekranında yeteneklerin üstüne gelince ne yaptıklarını okumak istedi. Artık sonuç tablosundaki silah ve pasif simgelerinde, hasar ve savunma dökümünün her satırında ("Diğerleri" dahil), kart seçerken alttaki kendi silahlarında, E, R, pasif, kadim güç ve komutan desteğinde, kahraman sayfasında çıkıyor. Kademesini, sayılarını, o turda ne yaptığını ve neye evrimleşeceğini yazar. Aynı işte sonuç tablosunda altı pasif simgesinin hasar yazısına binmesi düzeldi.
- **Kendini güncelleyen oyun.** Kullanıcı: "arkadaşlarım her seferinde oyunu yeniden indirmesin; client'i açsın, güncellensin, oyna'ya bassın, kullanıcı adı ve şifresiyle hesabına girsin, önceki oyunları ve bilgileri kayıtlı olsun." Önce güncellemeyi seçti. Yapıldı, nasıl çalıştığı ve denenenler bölüm 13 "Güncelleme ve hesap" içinde. Arkadaşlar bunu içeren ilk sürümü (0.13.0) son kez elle indirir. **Sıradaki: hesap.** Yeni sürüm çıkarırken üç dosya gerekir (CLAUDE.md "Yayın").
- Denemek için `game/build/SwarmPrototype.exe`, bütün kahramanlar açık başlasın diye `-- open`. Gece çalışmasının klasörü (`.claude/worktrees/gece-calismasi`) duruyor; içinde 83 saniyelik film var (`game/build/gece_ozeti.mp4`). Resimler `art/shots/` içinde. Kayıt 0.12.0 ile ortak.
- 0.12.0 ile aynı odaya giremez: kurallar değişti (üç sınıf, engellerin yeri).

**Yeni ne var:**

- **Üç yeni sınıf:** Paladin, Keşiş, Ozan (bölüm 4). Kendi modelleri, hareketleri, resimleri, simgeleri, sesleri, efektleri var. Açılmaları var olan üç hedefe bağlandı, yeni hedef `id`'si yok; o hedefi önceden bitirmiş olan kahramanı hemen açık bulur.
- **Haritalar:** her haritada anıt yapılar (`Maps.SITES`): tapınak, mezarlık, gül bahçesi, devrilmiş dev şövalye / dev iskelet, vaha, pazar, devrilmiş kral / taht, lahitler, buzun altında yılan / ejder sunağı, demirhane, kafesler, yıkık kapı. Aralarında yollar ve meydanlar. Rastgele kaya sayısı düştü (14-18 → 8-10), engel miktarı benzer kaldı. Duvar dışında kule, kemer, piramit, minare, dev kapı, donmuş şelale, yanardağ, ejder kafatası. Küçük haritada yollar görünür. Anıtların adı var (`Maps.SITES` `name`): ilk girişte ekranda belirir, harita seçme sayfasında "Görülecek yerler" diye yazar.
- **Her haritanın kendi canavarları** (`tools/models/skins.py`): çölde mumya, çakal, sütun taşıyan dev, yılan rahibi; mahzende donmuş ölü, buz cini, yeti; kalede korlu iskelet, ateş cini, iblis. Seçkinler ve Kara Şövalye de haritaya göre giyinir. Türler, boylar ve sayılar aynı, yalnızca kılık farklı. Barutçunun fıçısı her yerde kırmızı.
- **Evrim görünür** (`view/glory.gd`): silah, E ve R evrimleştikçe ayaktaki halka süslenir, üçü de evrimleşince ışıktan kanatlar açılır.
- **Canlı ayrıntılar** (`view/wildlife.gd`): kelebekler, kuşlar, yuvarlanan çalılar, savrulan kum ve kar, lav kabarcıkları; bulut gölgeleri; koşanın ayağından toz.
- **Günün vakti** (`Arena.HOURS`): her tur gündüz, gün batımı ya da gece geçer (mahzende kutup ışığı ve mor gece, kalede kül gecesi). Turun tohumundan gelir, odadaki herkes aynısını görür; kurallara etkisi yok. Denemek için `hour=0..2`.
- **Hava:** kral gelirken kararır ve fırtına çıkar, kral devrilince güneş açar (`Arena._weather`).
- **Animasyon:** Rahip'in hareketini paylaşan Nekromant, Şaman ve Druid kendi hareketine kavuştu; her canavar türü kendince ölür (iskelet dağılır, dev ağaç gibi devrilir, büyücünün cübbesi boşalır) ve korlanarak erir; vurulan sarsılır; kral devrilince kahramanlar sevinir; düşen arkadaşının yanında duran diz çöküp elini uzatır (`HeroMotion.helping`); çömelen dizini büker.
- **Efekt ve eşya:** Buz Çağı buz plakaları ve kristallerle; ışık sütunları; her kral kendi toprağından diken çıkarır (kemik, kumtaşı, buz, kor) ve arenayı kendi çitiyle kapatır; her birinin ayrı bir gelişi var (gökten, kumun içinden, buzdan belirerek, dalarak); kuleler yerden toz kaldırarak yükselir; uyarı çemberleri son anda parlar; mermiler kuyruklu yıldız gibi; deneyim taşları kesme taş; basit şekilden kurulan 18 eşya yeniden modellendi.
- **Gizlenen kahraman** bir çadırın ya da kulenin arkasında kalınca kendi renginde silueti görünür (`behind.gdshader`, 1,3 m'den derindeyse).
- **Kral çubuğu** ülkenin renginde, yarısında öfke işareti; öfkelenen kralın çevresinde kendi elementi döner.
- **Su:** vahada ışık oynar, içinden geçenin ayağında halkalar açılır (`pool.gdshader`); can çeşmelerinin ve Ulu Çeşme'nin suyu akar (`basin.gdshader`).
- **Görüntü anahtarı:** lobide "Zengin / Hafif" (`Progress.rich`, `view/quality.gd`). Hafif: %75 çözünürlük, tek gölge haritası, yarı ot, kımıldayan süsler yok. Hiç seçmemiş olan, tümleşik ekran kartında hafif, ötekilerde zengin başlar. Komut satırında `light`.
- **Yazılar ve ses:** akın duyurusu haritanın yaratığını söyler (`Maps.LIST` `pack`), Komutan'ın her harita için açılış sözleri var (`Talk.PLACE`), kral gelirken rüzgâr ve gök gürültüsü.
- **Kahraman sayfası:** üstüne gelinen kahraman küçük bir sahnede gerçekten dövüşür, sırayla silahını, E'sini, R'sini, sonra evrimli hallerini gösterir (`ui/demo.gd`).

**Ölçüldü:** `test_sim` 445, `test_layout` 480 (bilgi kutusu ve güncelleme sayfasından sonra 2439), `test_update` 59, `test_net` 53, `test_motion` 47 denetim, `test_input`; hepsi geçti. Yeni sınıflarla beş kişilik gerçek oda (60 ms gecikme, %3 kayıp) iki kez uzun süre oynadı (4 ve 7 dakika): `repairs 0`, `somebody idle 0`. Aynı odada iki tur da denendi. Dört kralla beş kişilik gerçek odada dövüşüldü (`tests/kings.sh`, 20-60 saniye, botlar her seferinde yenildi): `repairs 0`, `somebody idle 0`. Yeni sınıflarla üç kralla pencerede 100'er saniye dövüşüldü, biri (Keşiş, Mahzen) zafere ve sonuç ekranına kadar gitti; günlükte betik ya da shader hatası yok.

**Denge:** botlarla ölçüldü, bölüm 10 "0.13.0 sonuçları". Kısaca: yeni haritalar zorluğu değiştirmedi (207'şer turda %26 ve %25 zafer); Paladin ve Keşiş ilk halleriyle fazla güçlüydü, öteki yakın dövüşçülerin düzeyine indirildi; Ozan menzilliler gibi.

**Hız:** ekran kilitli olduğu için kare süresi her zamanki yolla ölçülemedi. Ekran dışında bir resme çizip eski sürümle karşılaştırıldı (500 düşman, 1920x1080): ekran kartının süresi Avlu'da %3, Kale'de %7 daha çok, Çöl ve Mahzen'de %14 daha az (son ikisi siluet ve su eklenmeden önce); kuralların hızı da aynı (tick 1,07 ms). Hafif görüntü ekran kartı yükünü üçte bir azaltıyor. **`measure_frames.gd` ekran açıkken yeniden çalıştırılmalı.**

**Denenmedi:** gerçek insanlarla oynanış, iki ayrı bilgisayar, zayıf ekran kartı, yeni seslerin kulağa nasıl geldiği.

### 0.12.0 ve öncesi

**0.12.0 yayında ve `main`'de** (etiket `v0.12.0`). Kullanıcı efektleri denedi: "efektleri beğendim, oyuna ekle, commit et ve yeni sürümü yayınla." Savunma dökümü ve beyaz kalkan için henüz bir şey demedi. Sonraki commit, gönderme ve yayın yine onun onayını ister.

- 0.11.0 ile aynı odaya giremez (sürüm numarası değişti), herkes yenisini indirmeli. Kurallar ve denge aynı.
- Efektler `game/view` içinde; 0.11.0'daki halleri `420ae83`'te durur. Kalan eski efektler sorulabilir (bölüm 13, "Görselde kalanlar").
- 0.12.0'da efektle ilgisi olmayan küçük düzeltmeler de var: `Wire.read_text` (bozuk isim baytları sessizce reddedilir, yoksa yabancı biri günlüğü binlerce hata satırıyla doldurabiliyordu); testler oyuncunun gerçek ayarlarını okumaz (`game/main.gd`).
- Kullanıcının Godot editörü bu projeyle açık olabilir (31 Aralık 23:57'de açıktı): kapatma.

**0.12.0 (1 Ocak 2027): savunma dökümü ve beyaz kalkan.** Kullanıcı efektleri denerken istedi: sonuç ekranında ne kadar can yenilendi, ne kadar hasar soğuruldu ve bunları hangi yetenek ve pasif sağladı; kalkan da LoL'deki gibi can barının sağında beyaz görünsün.

- Sonuç ekranında üçüncü sekme, "Savunma dökümü"; takım tablosunda "Yenileme" ve "Soğurma" sütunları. Kaynağı belli her şey ayrı satır: silah, E, R, pasif, sınıf pasifi, kadim güç, komutan desteği, demirci, iksir, çeşme, seviye atlama.
- **Nasıl sayılıyor:** yalnızca gerçekten dolan can sayılır (dolu cana gelen şifa sayılmaz). "Soğurulan" zırhın azalttığını, kalkanı, Buz Zırhı'nı, Meydan Okuma'yı ve dokunulmazken (Mucize, Hançer Dansı, atılma) boşa giden darbeyi kapsar. Bir darbe en çok bir tam can sayılır. Dosta verilen şifa ve koruma verenin hanesine yazılır, başlıkta "Dostlarına ..." diye ayrıca görünür. Düşenin kalkınca aldığı 2 sn'lik koruma kimseye yazılmaz.
- Kod: `PlayerState.healed` ve `warded` (kaynak -> miktar), `heal()`, `ward()`, `shield_to()`, `shelter()`; kartı olmayan kaynakların adı ve zırh ile yenilenmenin neyden oluştuğu `data/care.gd`.
- **Kurallar değişmedi:** eski ve yeni kurallarla aynı 28 bot turu oynatıldı (dokuz sınıf, takımlar, sürü ve krallar), parmak izleri bire bir aynı. Yeni ve eski (0.11.0) programların karıştığı dört kişilik odada `repairs 0`.
- Testler: `test_sim` 384, `test_layout` 462, `test_net` 53, `test_motion` 34 denetim, `test_input`; hepsi geçti.

**0.12.0 (1 Ocak 2027): efektler yenilendi.** Kullanıcı binbun3D'nin Godot patlama videosunu gönderdi ("Biraz da VFX geliştirelim", <https://youtu.be/hamI2n8xKiA>) ve ücretsiz bulup bulamayacağımızı sordu. Paketin ücretsiz sürümü CC0; kullanıcının onayıyla aynı yapımcının sekiz ücretsiz paketi indirilip okundu. Dosyaları projeye **konmadı**: her patlama için birkaç parçacık düğümü açıyorlar, bizde saniyede onlarca patlama var. Üslup ve shader fikirleri kendi toplu çizim düzenimize uyarlandı. Önce ve sonra: `art/shots/vfx_once_simdi.jpg`. Ayrıntı bölüm 13, "Efektler".

**0.11.0 (31 Aralık 2026): tek lobi, kodsuz oda, hasar dökümü.** Kullanıcı 0.10.1'i oynayıp yedi madde yazdı (bölüm 9, madde 9). Video menüler için yeniden incelendi: YouTube'un küçük resim şeritlerinden 5 saat 43 dakikanın tamamı 10 saniyede bir tarandı, 14 menü bölümü tam boy okundu. Orada her şey **tek bir lobide**: demirci ve hedefler odanın üstünde pencere olarak açılır. Bizde de artık öyle:

- **Oda dağılmaz.** Tur bitince oda kendiliğinden yeniden açılır (`HostSession._wind_down`); herkes sonuçlara bakar, demirciye gider, kahraman değiştirir, sonraki tur aynı odada ve aynı kodla başlar. Aradaki alışveriş hemen odaya bildirilir (`Wire.PERKS`). Önceden oda kurulurken alınmış olanlar geçerliydi: sonradan alınan ya da açılan şeyler oda yeniden kurulana kadar **hiç işlemiyordu**.
- **Kodsuz giriş.** "Oda açık" anahtarı (hatırlanır) açıkken arkadaşlar odayı sağdaki listede görür ve tek tıkla girer; çağrı da gönderilebilir. Ayrıntı bölüm 7.
- **Yeni ekranlar:** lobi, kahraman seçme, harita seçme, demirci, hedefler, yükleme ve sonuç ekranı; dokuz kahraman, dört harita ve dünya haritası için Gemini resimleri (`game/assets/art`).
- **Tur sonunda hasar dökümü:** her oyuncu için her silah, yetenek ve gücün verdiği hasar ve payı.
- **Düşene büyük geri sayım**, arkadaşlar sağ kenarda portre olarak.
- **Kayıt** artık güçlendirmeleri adıyla tutar, önceki kaydın yedeğini saklar.

`sim/` içine dokunulmadı, denge aynı. Bütün sayfalara ve iki kişilik gerçek bir odada düşme, kaldırılma, yükleme ve sonuç ekranlarına resimle bakıldı. **Kullanıcı bu sürümü henüz oynayıp yorumlamadı.** Yayın için onay verdi ("Bak, sonra yayınla"); sonraki commit, gönderme ve yayın yine onay ister.

**0.10.1 (31 Aralık 2026): takım aynı anda seviye atlar.** Kullanıcı 0.10.0'ı arkadaşlarıyla oynadı ve kızdı: "herkes aynı anda seviye atlamıyor, birbirimizin geliştirme seçmesini bekliyoruz." Sebep: ortak deneyim herkeste kendi Bilgelik çarpanıyla çarpılıyordu, seviyeler kayıyordu ve her seçimde oyun herkesi durduruyordu (2 kişi, 10 dakika: 121 duruşun 102'sinde biri boş bekledi). Şimdi deneyim ve seviye takımın; kişisel artı takıma bölüşülür (`RunSim.wisdom()`), toplam aynı kalır. Kopan oyuncunun seçimleri hemen kendiliğinden yapılır, dönünce kimseyi durdurmaz. Bilge Taşı (iki ek seçim) yalnızca tek kişilikte çıkar. Aynı turlarda sonra: 67 duruş, boş bekleyen 0. **Neden kaçmıştı:** oda botlarının hepsi aynı hızda öğreniyor ve anında seçiyordu. Artık `room.sh` farklı oyuncularla oynar ve `somebody idle` sayısını yazar.

**0.10.0 (31 Aralık 2026): görsel yenileme.** Kullanıcı "handoff.md oku, görsel geliştirmeye başla" dedi. Kutu modellerin tamamına yakını gitti: 9 kahraman, Komutan, 7 canavar türü ve 4 kral yeniden yapıldı, her türün kendi oranları ve kendi yürüyüşü, vuruşu var; dört haritanın zemini, ışığı, kayaları, duvarı ve duvar dışı ayrı; pelerinler dalgalanıyor. Kurallara (`sim/`, `data/`) dokunulmadı. Ayrıntı bölüm 13'te. **Kullanıcı bu görünümü henüz oynayıp yorumlamadı:** sıradaki adım onun izlenimi.

**0.7.0-0.10.0 `main`'de tek commit: `b5eef48` (31 Aralık 2026).** GitHub'a gönderildi ve `v0.10.0` olarak yayınlandı (kullanıcı "Gönder ve yayınla" dedi). Sonraki commit, GitHub'a gönderme ve yayın yine kullanıcının onayını ister.

**0.9.1 (31 Aralık 2026): büyük denge taraması.** Kullanıcı "testleri ve ölçümleri yap, oyun dengesine bak" dedi. 1500'den fazla bot turu oynatıldı, sonuçlar bölüm 10'da. En önemlisi: Kara Şövalye'nin ve Kemik Kral'ın üst üste binen çizgileri dolu candan tek vuruşta öldürüyordu, düzeltildi.

**0.9.0 (31 Aralık 2026): dokuz sınıf, zamanla açılan kahramanlar.** Kullanıcı "karakter sayısını 9'a çıkar, orada karakterleri zamanla açıyorduk, aynı şekilde yap" dedi. Barbar, Nekromant, Şaman ve Druid eklendi. Kahramanlar Swarm'daki merdivenle açılıyor (tablo bölüm 4'te). Denemek için `open` seçeneği hepsini açar, kayda dokunmaz.

**0.8.0 (31 Aralık 2026): Swarm'ın bütün mekanikleri.** Kullanıcı bir Swarm oynanış videosu verdi (5 saat 43 dakika). İlk geçişte 0.7.0 çıktı (yuvalar, evrimler, sandıklar, görevler, dükkân, rahip ve suikastçı); kullanıcı bunu yüzeysel buldu: "Tüm oyunu inceleyip mekanik ve arayüzlerini eklesene, beni tek tek uğraştırma." Bunun üzerine video baştan sona ve altyazısıyla incelendi. **Her mekaniğin bizdeki karşılığı [analiz.md](../analiz.md) tablosunda.** Yeni bir şey eklemeden önce oraya bak.

0.8.0'ın getirdikleri: 4 harita ve 4 kral, engeller, haritaların dev yapıları, üç tür kule, 5 görev, 6 sınama, 9 geçici destek, 11 yeni silah, 24 yeni kadim güç, dolaşan Komutan Aybars, hedefler ve kilitler, zar, 16 kalıcı güçlendirme, sesler ve müzik, konuşma kutusu, yükleme, zafer ve ödül ekranları, baş üstü can çubukları, üstüne gelince açıklama.

**Kullanıcı 0.7.0 ve sonrası için ayrıntılı oynayış izlenimi bildirmedi**, yalnızca genel olarak "fena değil" dedi. Dengeyi botlar ölçtü. Ondan önce onayladığı tek şey büyücünün ilk dengesiydi (bkz. bölüm 9).

**Co-op gerçek arkadaşlarla oynandı (0.10.0):** kullanıcı bağlantı sorunu bildirmedi; internet üzerinden mi aynı evden mi oynandığı ve kaç kişi olduğu bilinmiyor. Sesler kulakla dinlenmedi, yalnızca ölçüldü (yükseklik ve frekans dağılımı).

### Sohbetlerde yapılanlar (30 Aralık 2026'dan beri)

| Sürüm | İstek | Ne yapıldı |
|---|---|---|
| 0.6.0 | arkadaşlar indirip oynasın | GitHub'da yayınlandı |
| 0.7.0 | Swarm videosundaki mekanikleri ekle, 1-2 karakter daha | yuvalar, evrim, sandık, görev, dükkân, Rahip, Suikastçı |
| 0.8.0 | "tüm oyunu incele, beni tek tek uğraştırma" | bütün mekanikler ve arayüz, 4 harita, 4 kral, sesler |
| 0.9.0 | 9 karakter, zamanla açılsın | Barbar, Nekromant, Şaman, Druid, açılma merdiveni |
| 0.9.1 | test et, ölç, dengeye bak | 1500'den fazla bot turu, iki büyük hata ve denge düzeltmesi |
| 0.10.0 | görsel geliştirmeye başla | bütün karakterler, canavarlar, haritalar ve eşyalar yeniden modellendi |
| 0.10.1 | takım aynı anda seviye atlasın | ortak deneyim ve seviye, beklemeyi yakalayan testler |
| 0.11.0 | oda dağılmasın, kodsuz girilsin, menüler videodaki gibi olsun, hasar dökümü | tek lobi, oda bulma, yeni ekranlar ve resimler |
| 0.12.0 | sonuç ekranında can yenileme ve soğurma, can barında beyaz kalkan | savunma dökümü sekmesi, kaynağa göre sayaçlar, `Look.life` |
| 0.12.0 | videodaki gibi patlama efektleri | bütün patlamalar, kılıç izi, ejder nefesi, yıldırım, yanan yer, zehir |
| 0.13.0 | gece boyunca görsel, animasyon, harita, yeni karakter; yetenek açıklaması; kendini güncelleyen oyun | üç sınıf, bilgi kutusu, güncelleyici, anıtlı haritalar, haritaya özel canavarlar, hava, kanatlar, canlı kahraman sayfası |
| 0.13.1 | alt ajanlarla 1-5 kişilik deneme, sonra "bütün hataları düzelt" | yedi hata: Ölüm Dalgası, zırh, uzaktaki arkadaş, Cellat, hasar tablosu, yenilgi sebebi, oklar ve sayaçlar |
| 0.14.0 | arkadaşlarla oynarken: geçmiş sekmesi, düşünce arkadaşını izleme, Tab'da E ve R | geçmiş sayfası, izleme kamerası, Tab'da arkadaşların E ve R'si |
| 0.15.0 | arkadaşlarla oynadıktan sonra altı istek | yerinde kalkma, Rahip'in E'si, yeşil can sayıları, tank Savaşçı, yaratıklar %10 zayıf, çıkarken soru |
| 0.16.0 | Rahip'in E'si onunla gelsin; dalga dalga gelsinler, nefes alalım; renk cümbüşü azalsın; kahraman, yetenekler ve fare kaybolmasın | dalgalar ve nefes, sakin efektler, kendi kahramanının işaretleri, büyük fare |
| 0.17.0 | "tempo" anlaşılmıyor; dalgalar dağılmasın; 51 sn savaş, 9 sn nefes; canavarlar %10 güçlensin | "saldırı hızı", Tab'da sayıların açıklaması, dağılmayan dalgalar, %10 güçlü canavarlar |
| 0.18.0 | düşman ve dost yetenekleri ayırt edilsin; Tab'dan arkadaşın efektleri kapatılsın; handoff.md bölünsün | kırmızı yalnızca düşmanın, dost renkleri, efekt düğmesi, `notlar/` klasörü |
| 0.19.0 | gece: yaratıklar dışarıdan gelsin; kare olmayan en az 5 yeni harita; yalnızca boss'lu son bölüm, 5 yeni boss, şartlı fazlar; can çalma; en az 5 yeni karakter; ajanlarla oyna, yayınla | dış çizgili dokuz harita, kral meydanları, dokuz kral ve 11 şart, can çalma pasifi, silahları ve güçleri, altı kahraman |
| 0.20.0 | Kıyamet Çanı düşmanı savursun (önce ayrı dalda denendi, beğenildi); bekleme süresi resmin üstünde yazsın; haritalar tek parça olsun, yaratıklar yalnızca dışarıdan gelsin | `Horde.hurl`, `Look.weapon`, dokuz haritanın yeni çizgisi, beş yeni harita resmi |
| 0.21.0 | oyun kendini tekrar ediyor: boss'lardan taş düşsün, envantere gelsin, E ve R'ye üçer takılsın, 20 taş; seçim ekranı videodaki gibi, sınıfların artısı ve eksisi görünsün; yetenek ve fiziksel hasar ayrılsın; ajanlarla 1-5 kişi oyna, yayınla | yirmi taş ve envanter, kartlara karışan taşlar, iki hasar türü ve Büyü Gücü, `data/traits.gd`, yeni kahraman sayfası, `tests/variety.gd` |
| 0.22.0 | vuruş hissi rehberi (`index.html`): karakterler ağırlık kazansın, Barbar iri ve hantal, Büyücü küçük ve ince; Barbar'da otomatik nişan hatası, E'de çöküp sıçrama, savuruş; main ile birleştir, yayınla | Barbar ve Büyücü kendi gövdeleriyle baştan, havaya kaldırma, `RunSim._take_aim`, `Arsenal.HEFT` ve `ENDS`, `weight_view.gd`, `spell_view.gd`, `preview_weight.gd` |

0.11.0'ın son hali: bütün testler geçti (`test_sim` 368 denetim, `test_net` 53, `test_layout` 432, `test_motion` 34, `test_input`), exe derlendi (131 MB). Derlenen oyunla dört ayrı program aynı odada iki tur oynadı: arkadaşlar odayı kodsuz buldu, arada demirciden alınanlar herkeste işledi, `repairs 0`, `somebody idle 0`. Takım dengesi 0.9.1'den beri ölçülmedi. Kare süreleri bölüm 13'te. `test_input` çıkışta birkaç "leaked" uyarısı yazar, 0.9.1'de de vardı.

## 9. Kullanıcının geri bildirimleri

1. İlk büyücü sürümü: **çok kolay.** Karakter hızı iyi, kamera iyi. Füze çok güçlü olduğu için meteora gerek kalmamış. Otomatik nişan açıkken meteor fareye gitmiyormuş.
2. Dengeden sonra: **zorluk "tam kararında".** Sürü bölümünün zorluğuna istenmeden dokunma. Hıza ve kameraya da dokunma.
3. Her sınıfın, Swarm'daki gibi kendi pasifi olsun.
4. Karakterler silahlarını gerçekten kullansın (okçu oku sırtından alıp taksın). Mixamo kullanılabilir.
5. Co-op 2, 3, 4 ve 5 kişi için ayrı zorlukta olsun; arkadaşlarla denenecek.
6. 0.7.0 için: iş yüzeysel kalmış. Bir kaynağı incelerken tamamını incele, eksikleri kullanıcıya saydırma, soru sorma.
7. 0.9.1 için: "Şimdilik oyun fena değil, iyi gözüküyor." Görsellik, animasyonlar, karakterler ve haritalar daha iyi olabilir. Blender, Cascadeur ve Gemini Pro kullanımı onaylandı.
8. 0.10.0 için (arkadaşlarıyla oynadı): takım aynı anda seviye atlamalı, kimse başkasının seçimini beklememeli. Böyle bir hatanın testlerde görülmemesine kızdı: co-op'u gerçek insanlar gibi, birbirinden farklı oyuncularla dene.
9. 0.10.1 için (arkadaşlarıyla oynadı): demirciden sonra oda yeniden kurulmasın; düşen kişi ne zaman kalkacağını hemen görsün; arkadaşlar kod olmadan, LoL'deki gibi odayı görüp girsin; demirci ve hedefler yeni sürüme geçsin (geçiyor); menüler videodaki gibi olsun; oyun sonunda hangi yetenek ne kadar vurmuş görünsün. Hepsi 0.11.0'da.
10. 0.11.0'dan sonra: bir patlama videosu gönderdi, efektler onun gibi olsun istedi; ücretsiz paket bulunabilir mi, kendimiz yapmak için hangi uygulama gerekir diye sordu. Blender, Cascadeur, Tripo ve Google görsel/video üretimini "hepsini senin altına hizmet etmesi için bağlamıştım" dedi. Efektler için hiçbiri gerekmedi. Tripo'nun kredi harcadığı ve önce sorulması kuralı değişmedi.
11. Ekranda bir şey izlerken oyun penceresi açılmasına itiraz etti ("bir şey izliyoruz ekran açma"). Sonra izin verdi. Pencere açan işleri kısa tut ve sona topla.
12. Yeni efektler için: "efektleri beğendim." Denerken sonuç ekranında can yenileme ve hasar soğurma dökümü, can barında LoL'deki gibi beyaz kalkan istedi; ikisi de 0.12.0'da.
13. 0.13.0 için: "denedim ve beğendim, mainle birleştir." Yanında sonuç ekranında yetenek açıklaması, kendini güncelleyen oyun ve hesap istedi. Gece çalışmasını arkadaşlarıyla mı yoksa yalnız mı denediğini söylemedi; denge üzerine bir şey demedi.
14. 0.14.0 çıktıktan sonra (üç kişi oynarken): ölen olduğu yerde doğsun; Rahip E'yi üstüne açsın; yenilenen can yeşil "+34" diye görünsün; Savaşçı "tank kassa da tank olamıyor"; **"en basitte bile 3 kişi asla kazanamıyoruz"**, bütün yaratıklar %10 düşsün; çarpı ile çıkarken sorsun. Hepsi 0.15.0'da. Botların üç kişilik turları o sırada 0,65 yardımla 8'de 6 kazanıyordu: demek ki bu grup 0,65'ten zayıf oynuyor, 0,35 (8'de 1) daha yakın duruyor. Takım dengesine bakarken ikisini de ölç.
15. 0.15.0'dan sonra (arkadaşlarıyla oynadı): "rahibin açtığı e skili rahiple birlikte ilerlesin"; "yaratıklar dalga dalga gelsin, arada nefes alalım"; "oyun sonunda epilepsi krizi geçireceğiz, renk cümbüşünü biraz azalt"; bir süre sonra kendi yeteneklerini, karakterini ve fareyi göremiyorlar. Hepsi 0.16.0'da. Görünürlüğe "dokunma" kararı böylece kalktı.
16. 0.16.0'dan sonra: "tempo ne, arkadaşlarım tempo ne işe yarıyor anlamadı"; "dalgalar dağılmasın, savaşmaya devam etsinler"; "51 saniye savaşalım, 9 saniye nefes alalım"; "canavarların can ve atakları %10 artsın". Hepsi 0.17.0'da. Efektler ve fare için bir şey demedi.
17. 0.17.0'dan sonra (arkadaşlarıyla oynadı): "düşman ve dost skill'lerinin ayırt edilemediği hakkında geri bildirim aldım", dost yeşil, mavi, sarı; düşman kırmızı olsun; Tab'dan istenen arkadaşın efektleri kapatılabilsin ki Rahip gibi önemli karakterler izlenebilsin; handoff.md bölünebilir ya da özetlenebilir. Hepsi 0.18.0'da.
18. 0.18.0 yayınlandıktan sonra, 2 Ocak 2027 gecesi uyumadan önce: "En az 5 saat çalışmanı istiyorum. Her şeye onay veriyorum. Bana bir şey sorma." Altı isteği bu dosyanın başında (0.19.0) ve yukarıdaki tabloda. Vladimir, Riven ve Jinx'i özellikle istedi (Kan Lordu, Sürgün, Fişekçi). 0.18.0 için bir şey demedi.
19. 0.19.0'dan sonra, 2 Ocak 2027: geri itme istedi ve ayrı dalda denedi: "beğendim ana oyuna ekle. Yeteneklerin cooldown süresi de üstünde yazsın." Ardından: "Haritalar tek parça olsun, koridor falan olmasın. Yaratıklar haritanın ortasındaki uçurumdan çıkıyor, onu kaldır. Haritanın sınırları dışından gelsinler." Hepsi 0.20.0'da. Krallar, yeni kahramanlar ve can çalma için bir şey demedi.
20. 0.20.0'dan sonra, 2 Ocak 2027: **"Oyun belli bir süre oynadıktan kendini çok tekrar ediyor."** "Savaşçı karakterini aldığımda da büyücü karakterini aldığımda da hemen hemen aynı skilleri alıp, aynı pasiflerle birleştirip skilleri geliştirmeye çalışıyoruz. Ancak bu durum bir müddet sonra sıkıcı hale geliyor." Çözümü de o önerdi: boss'lardan düşen, genel envantere gelen ve turdan önce E ile R'ye üçer takılan taşlar. Yanında: seçim ekranı videodaki gibi olsun, her sınıfın artısı ve eksisi görünsün, yetenek ve fiziksel hasar ayrılsın. "Her şeye onay veriyorum. Bana bir şey sorma"; en sonda ajanlarla 1-5 kişi oynanıp yayınlansın. Hepsi 0.21.0'da. Asıl derdi **çeşitlilik**, güç değil: yeni bir şey eklerken buna bak.
21. 0.21.0'dan sonra, 2 Ocak 2027: vuruş hissi rehberini (`index.html`) verdi. Üç sınıflık ilk denemeye (donma ve duruş) "az hissediliyor" dedi, sonra: "Barbar tek balta ile savaşsın. Çok daha yavaş vursun ama çok daha geniş alana daha güçlü vursun [...] havaya kaldırma her vuruşta gerçekleşir [...] Daha ağır ve daha kuvvetli hissettirmesini istiyorum yani." Tek sınıfla başlayıp beğendikçe ötekilere geçmek onun kararı. Yeni Barbar'ı **beğendi**; üç düzeltme istedi (otomatik nişanda dönen balta, E'de çöküp güç toplama, savuruş animasyonu) ve Büyücü'ye geçildi.

## 12. Bulunan ve düzeltilen hatalar

Açık duranlar [handoff.md](../handoff.md) içinde.

### 0.21.0'ı yaparken bulunanlar (2 Ocak 2027)

**Kod incelemesi (üç ajan buldu, üçü denetledi), on beş hata.** Kayıt: taşlar ayrı dosyaya alındı, çünkü 0.20.0 ve öncesi ana kaydı bilmediği alanları atarak yazar; aynı turun altını ve taşı iki kez ödenmez; `-- open` ile denenen dizilim kaydı bozmaz; tur yarıda kalınca da odaya yeni taşlar bildirilir. Kurallar: Yıldıztaşı sonradan vuran E ve R'leri de genişletir (Barbar, Keşiş, Sürgün, tuzak, totem, dokunaç, ordu); Akuamarin yeteneğin kendi kısa yavaşlatmasına ezilmez; Aytaşı kanca, kanat ve vebada da işler; Deniz Kâhini'nin çağırdığı dokunaçlar E sayılır; Kantaşı kralın kalkanına vururken de can verir.

**Elle oynanan turlar (ajanlar, 1-5 kişi, iki tur; bulunanlar ayrıca denetlendi).**

- **Kehribar çok güçlüydü:** R'nin beklemesini tek taşla %40 kısaltıyordu. Safir ve Lacivert'le birlikte Barbar, Suikastçı ve Kan Lordu'nu sürenin %90-100'ünde dokunulmaz yapıyordu. Kehribar'a tavan geldi (%15/20/26), koruyan yeteneklerde hız taşları %40 işler (`Stones.SHELTERS`).
- **İnci** beş kez düzeltildi: üst üste birikiyordu; öteki kalkanları yiyordu; hasar görmemişse yenilenmiyordu; zayıfı güçlünün süresini kısaltıyordu; Ulu Kalkan açıkken hiç vermiyordu. Son hali `PlayerState.pearl_to`.
- **Oniks'in bedeli** geri sarma ve Mucize ile geri alınıyordu; artık yetenekten sonra ödenir. **Kantaşı** dolu canda hakkını yakıyordu. **Gül Kuvarsı** yazdığından az ekliyordu.
- **Beş taş yuvasını hak etmiyordu** (Obsidyen, Lal, Aytaşı, Gül Kuvarsı, Oniks: ötekilerin beşte biri, onda biri kadar). Payları 1,6-2 katına çıktı; aynı yetenekte Obsidyen, Lal, Aytaşı ve Oniks artık çarpılmaz, **toplanır** (`Horde._gem`). Gül Kuvarsı (kritik şansı), Kaplangözü ve Ametist (bir türün bütün hasarı) hâlâ çarpar: en güçlü birleşimi ararken bunlara bak.
- **Öteki sayılar da ilk elle oynanan turlardan sonra değişti:** Kaplangözü ve Ametist bir türün bütün hasarını çarptığı için kısıldı (E %20 → %10, R %30 → %25); Çakmaktaşı, Zümrüt ve Yeşim az işe yaradığı için güçlendi; taşların kendi hasarı seviyeyle daha hızlı büyür (`Stones.growth`).
- **Turlar yine benziyordu:** taşlar yalnızca E ve R'yi değiştirince aynı silahlar alınıyordu. Çözüm kartlara karışmaları oldu (`Stones.CALLS`) ve sınıfların yatkın pasifleri (`Traits` `calm`). Pasif çağrısı 4 kattan 2,5'a indi: her iki ekranda bir aynı pasif geliyordu. "Öner" bütün fiziksel sınıflara Kaplangözü ile Çakmaktaşı, bütün yetenek sınıflarına Yakut ile Ametist veriyordu; artık sınıfın kendi silahına ve pasifine bakar (`Stones._kin`, `BITES`).
- **Taşın işe yarayıp yaramadığı görünmüyordu;** artık her taş ne kazandırdığını yazar (`Sockets.gave`).

**Öteden beri olup bu arada bulunanlar:** atılışın sonunda bir kez olacak iş iki karede birden oluyordu (`dash_left <= RunSim.TICK * 1.5`; doğrusu `<= RunSim.TICK`): Barbar'ın inişi, Savaşçı'nın Boğa Akını ve Keşiş'in Kasırga Tekmesi artık bir kez ama iki kat vurur (Barbar'ın kartı 65 yerine 130 yazar), yani güçleri aynı; Kan Sınaması süreyi boşa sayıyordu (artık ilk öldürmeden); Ejderha Balistası fiziksel kahramanların hepsinde hasarın %40'ıydı; altı silah hiç iş yapmıyordu; zarla geri yollanan kart hemen geri geliyordu.

### 0.13.0 denemesinde bulunanlar, 0.13.1'de düzeltilenler (1 Ocak 2027)

Beş alt ajan, `tests/play.sh` ile: kartları ve kararları kendileri verdi, küçük kaçınmaları bot yaptı (hasarın yarısı geri, demirci yarı dolu). 1-5 kişiyle 12 tam turda 10 zafer; yenilgiler Ozan tek başına (kral %6 canla) ve Savaşçı-Şaman-Suikastçı (sınama, 5:39). Zafer oranı `measure.py` sayılarıyla kıyaslanmaz. Kralın önünden başlayan üç ek dövüş: Çöl, Macera kazanıldı; Zor, 45. seviye iki kişi 13 ve 20 saniyede yenildi. Ayrıca 2, 3, 4 ve 5 kişilik gerçek odalar yedişer dakika: `repairs 0`, `somebody idle 0`.

**Doğrulanan hatalar, hepsi 0.13.1'de düzeltildi** (kullanıcı: "Bütün hataları düzelt"). Her birinin testi `tests/test_sim.gd` içinde, adı parantezde:

1. **Ölüm Dalgası takımda iki karede öldürüyordu** (0.10.0'dan beri): vurulanı yazıyor ama vurmadan önce bakmıyordu. Artık herkesten bir kez canının yarısını alır (`test_trials_in_a_party`).
2. **Zırh çember dışında ve lavda öldürüyordu** (0.10.0'dan beri; 120 canla 0 zırhta 8,3 sn, 6 zırhta 1,3 sn). `hurt_player(..., bare)` artık zırhı hiç hesaba katmaz, çağıran da eklemez (`test_armour_never_kills`).
3. **Kuşatma ve Zincirli Çember uzaktaki arkadaşı da yakıyordu.** Artık yalnızca başlarken çembere 10 m'den yakın olanı ve sonradan içine gireni bağlar (`Quest.bound`, `Quest.outside`); düşen serbest kalır. Ekranda "Çemberin dışındasın, canın eriyor" ya da "Uzaktasın, bu çember seni bağlamıyor" yazar; lav için de bir uyarı var (`Hud._burning`).
4. **Cellat "Kara Şövalye" diye görünüyordu.** `RunSim.slayer` ve `slayer_health`: kendi adı, kendi barı, tam candan başlar; şövalyeyle aynı andaysa iki bar alt alta (`Hud.knights`). Ölümü "knight" hedefine sayılmaz, seçkin sayısına sayılır (`test_executioner_is_not_the_knight`).
5. **Hasar dökümü yanlış kişiye yazıyordu.** Mühür içinde duranlara bölünür, fıçı barutçuyu vurana (kendisi patladıysa en yakındakine), Mancınık barutu getirene, Komutan en yakınındakine. Üçünün kendi adı var: `&"seal"`, `&"trebuchet"`, `&"guide"` (`test_damage_goes_to_who_did_it`).
6. **Yenilgi sebebi yazmıyordu.** `p.felled_by` ve `data/perils.gd`: perdede, sonuç sayfasında ve "Düştün" yazısının altında "Seni düşüren: ..."; kralın kalan canı da yazar (`test_what_brought_me_down`).
7. **Küçükler:** Karanlık'ta tek sayaç; son kule 9:35'te yıkılır, son görevin saati 10:00'da biter ve "Görev yarım kaldı" der (`test_last_tower`); ikinci barut fıçısı 30 sn ekler; erzak ve barut okları yalnızca kendi yüküme bakar; periler ve çuvallar haritada nokta, perilere ok var; arkadaş okları hiçbir yazının üstüne binmez (`TeamView.free_place`, yerler `Hud.busy`, denetim `test_layout.gd`).
