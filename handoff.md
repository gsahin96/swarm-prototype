# Handoff: Swarm prototipi

Son güncelleme: 1 Ocak 2027. Yayında olan **0.17.0** (dağılmayan dalgalar, %10 güçlü canavarlar, "tempo" yerine "saldırı hızı"); kendini güncelleyen ilk sürüm 0.13.0'dı. Bu dosya projenin tüm geçmişini, kararlarını ve durumunu anlatır. Günlük çalışma kuralları [CLAUDE.md](CLAUDE.md) içindedir.

## 1. Proje nedir

League of Legends'ın kaldırılan **Swarm** modunun hissini, klasik MMORPG sınıflarıyla (büyücü, okçu, savaşçı, rahip, suikastçı, barbar, nekromant, şaman, druid, paladin, keşiş, ozan) kendi oyunumuzda yapıyoruz. Yukarıdan bakılan 3D bir sürü hayatta kalma oyunu: silah kendiliğinden vurur, oyuncu hareket eder, E ve R kullanır, kart seçer, silahlarını evrimleştirir, görev yapar, 10. dakikada boss gelir.

- Motor: Godot 4.7.2 (standart sürüm, .NET değil), dil GDScript.
- Karakterler, canavarlar ve haritalar Blender'da betikle yontuldu (bölüm 13), hareketlerin temeli Mixamo.
- Oyun içi yazılar Türkçe.
- "Swarm" yalnızca çalışma adı. Riot'un isimleri, karakterleri, görselleri, sesleri ve harita düzenleri kullanılamaz. Yayınlanırsa ad değişmeli.

## 2. Şu anki durum

### Yeni sohbet buradan başlasın (1 Ocak 2027)

**0.17.0 yayında (1 Ocak 2027).** Aynı gün önce 0.16.0, 0.15.0, 0.14.0 ve 0.13.1 (yedi hata düzeltmesi), ondan önce 0.13.0 çıktı: kullanıcı uyurken yapılan gece çalışması (görsel, animasyon, harita, üç yeni sınıf), yetenek bilgi kutusu ve kendini güncelleme. Kullanıcı geceyi denedi: "denedim ve beğendim, mainle birleştir"; sonra "Yayınla" dedi. 0.13.1'i aynı akşam arkadaşlarıyla oynadı; Arkadaşlarıyla oynamayı sürdürdü (bilgisayarındaki oyun 0.14.0'a güncellenmişti), altı istek çıktı; 0.15.0 onlar. Onu da oynadı, üç istek daha geldi; 0.16.0 onlar.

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

**0.8.0 (31 Aralık 2026): Swarm'ın bütün mekanikleri.** Kullanıcı bir Swarm oynanış videosu verdi (5 saat 43 dakika). İlk geçişte 0.7.0 çıktı (yuvalar, evrimler, sandıklar, görevler, dükkân, rahip ve suikastçı); kullanıcı bunu yüzeysel buldu: "Tüm oyunu inceleyip mekanik ve arayüzlerini eklesene, beni tek tek uğraştırma." Bunun üzerine video baştan sona ve altyazısıyla incelendi. **Her mekaniğin bizdeki karşılığı [analiz.md](analiz.md) tablosunda.** Yeni bir şey eklemeden önce oraya bak.

0.8.0'ın getirdikleri: 4 harita ve 4 kral, engeller, haritaların dev yapıları, üç tür kule, 5 görev, 6 sınama, 9 geçici destek, 11 yeni silah, 24 yeni kadim güç, dolaşan Komutan Aybars, hedefler ve kilitler, zar, 16 kalıcı güçlendirme, sesler ve müzik, konuşma kutusu, yükleme, zafer ve ödül ekranları, baş üstü can çubukları, üstüne gelince açıklama.

**Kullanıcı 0.7.0 ve sonrası için ayrıntılı oynayış izlenimi bildirmedi**, yalnızca genel olarak "fena değil" dedi. Dengeyi botlar ölçtü. Ondan önce onayladığı tek şey büyücünün ilk dengesiydi (bkz. bölüm 9).

**Co-op gerçek arkadaşlarla oynandı (0.10.0):** kullanıcı bağlantı sorunu bildirmedi; internet üzerinden mi aynı evden mi oynandığı ve kaç kişi olduğu bilinmiyor. Sesler kulakla dinlenmedi, yalnızca ölçüldü (yükseklik ve frekans dağılımı).

### 30 Aralık - 1 Ocak sohbetlerinde yapılanlar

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

0.11.0'ın son hali: bütün testler geçti (`test_sim` 368 denetim, `test_net` 53, `test_layout` 432, `test_motion` 34, `test_input`), exe derlendi (131 MB). Derlenen oyunla dört ayrı program aynı odada iki tur oynadı: arkadaşlar odayı kodsuz buldu, arada demirciden alınanlar herkeste işledi, `repairs 0`, `somebody idle 0`. Takım dengesi 0.9.1'den beri ölçülmedi. Kare süreleri bölüm 13'te. `test_input` çıkışta birkaç "leaked" uyarısı yazar, 0.9.1'de de vardı.

## 3. Çalıştırma

Oyuncu sürümü `game/build/SwarmPrototype.exe` (depoda yok, derlenir). Arkadaşlara verilen bağlantı, her zaman son sürüm: <https://github.com/gsahin96/swarm-prototype/releases/latest> (depo herkese açık, tek dosya `SwarmPrototype.exe`, 125 MB). 0.12.0 orada yayında; eski sürümlerle aynı odaya giremez, herkes yenisini indirmeli.

Yeni sürüm yayınlamak: `config/version` değerini artır, testleri çalıştır, derle, değişikliği GitHub'a gönder, sonra `gh release create v<sürüm> game/build/SwarmPrototype.exe --title "Swarm Prototype <sürüm>" --notes-file <not dosyası>`. Dosya adı aynı kalsın, yoksa bağlantılar bozulur. Önceki notları örnek al: `gh release view`.

Godot PATH'te değil. `C:\Godot_v4.7.2-stable_win64.exe` bir **klasördür**, içindekiler:

- `Godot_v4.7.2-stable_win64.exe`: editör
- `Godot_v4.7.2-stable_win64_console.exe`: komut satırı ve testler için bu

Derleme, `game/` içinden: `<konsol exe> --headless --path . --export-release Windows build/SwarmPrototype.exe`. Export şablonları kurulu. Yeni bir kopyada önce `--headless --path . --import` çalıştır.

Yararlı seçenekler (`--` sonrasına yazılır): `boss=36` doğrudan boss'a götürür, `hero=archer` (mage, archer, warrior, priest, rogue, barbarian, necromancer, shaman, druid, paladin, monk, bard) menüyü atlar, `open` bütün kahramanları açar, `gear=axes6,frost3` silahları o kademede verir, `level=2` zorluğu, `map=0..3` haritayı, `hour=0..2` günün vaktini seçer, `light` hafif görüntüyle açar, `quest=0..10` bir görevi hemen başlatır, `tab` Tab panelini açık tutar, `bot` botla oynatır (sessizdir, ses için `sound`), `god` botu ölümsüz yapar, `skip=150` o saniyeye atlar, `shots=<klasör> every=1 quit=8` resim çekip kapanır. Tam liste [game/main.gd](game/main.gd) başında.

## 4. Oyunun içeriği

**Tuşlar:** WASD hareket, fare nişan, E yetenek, R ulti (6. seviyede açılır), C otomatik nişan, 1-2-3 kart seçimi, 4 zar (kartları yeniden çeker), Tab evrim tablosu ve sayılar (üstüne gelince açıklama), tekerlek yakınlaştırma, Esc duraklatma (co-op'ta oyun durmaz).

### Sınıflar

| | Silah | Pasif | E | R |
|---|---|---|---|---|
| Büyücü (100 can) | Arkan Füzeler | Büyü Akışı: E veya R sonrası 3 sn %50 hızlı füze | Meteor | Buz Çağı |
| Okçu (90) | Delici Oklar | Avcı Adımı: 12 m koşunca dev ok | Sıçrayan Atış | Ok Yağmuru |
| Savaşçı (120) | Geniş Kılıç, seçkin ve boss'a 2,5 kat | Savaş Öfkesi: 90 vuruşta 5 sn tam daire savurma, can | Kalkan Hücumu: koşar, devirir, canı ve zırhı kadar kalkan (4 sn) | Meydan Okuma: çeker, darbelerin %60'ını keser, 12 m yakındaymış gibi canavarları üstüne alır |
| Rahip (100) | Kutsal Küreler, düşmandan düşmana sıçrar | İnanç: 45 vuruşta kendine ve 8 m içindeki dostlara %7 can, çevreye hasar | Kutsal Alan: çevresinde açılır, onunla yürür, iyileştirir ve yakar | Mucize: %40 can, düşenleri kaldırır, 2,5 sn korur |
| Suikastçı (95) | İkiz Hançerler, kısa menzil | Kan Dansı: art arda öldürme hız verir (30'a kadar), darbe yarısını götürür | Gölge Adımı: 8 m ışınlanma, iki uçta hasar | Hançer Dansı: 2,4 sn dokunulmaz |
| Barbar (110) | Çifte Balta, her isabet can verir | Kan Öfkesi: canı azaldıkça %60'a kadar hızlı vurur | Yer Yaran: fareye sıçrar, yeri yarar | Ölümsüz Öfke: 4 sn ölemez, tam daire savurur |
| Nekromant (95) | Ruh Oku, hedefini kendi arar | Ölüleri Çağır: 16 öldürmede bir iskelet kalkar (en çok 4), vurduğu düşman yerinde kalır | Kemik Mızrağı: herkesi deler | Ölüler Ordusu: 6 iskelet, 12 sn |
| Şaman (100) | Zincir Şimşek, 2 düşmana atlar | Ataların Öfkesi: 45 çarpmada şaman ve totemleri yeri sarsar | Ata Totemi: 10 sn çevresini döver | Fırtına Ruhu: 5 sn çevreye yıldırım |
| Druid (105) | Diken Kökü, önünde yerden çıkar | Şifa Çiçekleri: 22 öldürmede bir çiçek, basan %8 iyileşir | Sarmaşık: 3 sn yere bağlar | Ayı Biçimi: 8 sn, kalın post, pençe |
| Paladin (110) | Işık Gürzü, önünde yeri döver | Kutsal Yemin: her zırh puanı hasarı %4 artırır; 60 isabette (bir vuruştan en çok 5 sayılır) kendine ve 9 m içindeki dostlara %12 kalkan | Dönen Kalkan: düşmandan düşmana seker, koluna döner, her isabeti kalkan verir | Işık Kalesi: içindekiler yarım hasar alır, mermiler kenarında söner |
| Keşiş (105) | Demir Yumruk, her dördüncüsü tam daire tekme | İç Güç: her uçan tekmeden sonra 2,2 sn %32 hızlı, %20 sert | Uçan Tekme: içlerinden uçar, 2-3 hakkı birikir | Ruh Ejderi: çevresinde dönen ejder değdiğini yakar |
| Ozan (95) | Neşeli Notalar, herkesi delip geçer | Nakarat: her dördüncü ezgi patlar, 10 m içindekilere %15 saldırı hızı, %8 koşma hızı | Yankı: ses halkası gider, geri dönerken bir daha vurur | Büyük Final: çevredekiler dans eder, dostlar her vuruşta %2 iyileşir |

**Açılma sırası** (`Progress.FREE` ve `Progress.DEEDS`; parantez içi Swarm'daki karşılığı):

| Kahraman | Nasıl açılır |
|---|---|
| Büyücü, Okçu | baştan açık (orada da iki karakter) |
| Savaşçı | bir silahı 2. kademeye çıkar (aynı) |
| Rahip | bir silahı 4. kademeye çıkar (aynı) |
| Barbar | Kızıl Çöl'de kazan (2. harita) |
| Nekromant | Buz Mahzeni'nde kazan (3. harita) |
| Şaman | Zor'da Kızıl Çöl'de kazan (Zor'da 2. harita) |
| Suikastçı | Zor'da toplam 25 seçkin (aynı) |
| Druid | Zor'da toplam 20 sınama (aynı) |
| Paladin | Kül Kalesi'nde kazan (`win3`) |
| Keşiş | bir turda 4 evrim (`evolve4`) |
| Ozan | bir turda 5 görev ve sınama (`towers7`) |

Toplanan sayılar (`Progress.TOTALS`) turdan tura birikir, kaybedilen turlar da sayılır. Odaya katılan arkadaş kendi açtığı kahramanları seçebilir.

Hareket hızı hepsinde 5,6 m/sn. Seviye için gereken XP: `5 + 4l + 0,6l²`.

### Güçlenme ([game/data/arsenal.gd](game/data/arsenal.gd), kart seçimi [game/data/upgrades.gd](game/data/upgrades.gd))

- **5 silah yuvası** (ilki sınıfın kendi silahı) ve **6 pasif yuvası** (son ikisi kilitli başlar). Herkese açık 21 silah, 12 pasif. 10 silah baştan açık, 11 silah ve Bilgelik pasifi hedeflerle açılır.
- Silah, E ve R 5 kademedir. **Evrim** altıncı adımdır: silah için eşi olan pasif de gerekir (kartta ve Tab'da yazar), E ve R için gerekmez. **Evrim yalnızca sandıktan çıkar**; hazır olan varsa ekranda "EVRİM HAZIR" yazar.
- **Sandık** (seçkin, Kara Şövalye, sınama ödülü) tek kart gösterir ve yerde bekler.
- Yeni silahların toplam çıkma şansı, kaç silah açık olursa olsun aynıdır (`Upgrades.weight`). Yoksa havuz büyüdükçe bütün kurulumlar zayıflıyor; ölçüldü.
- **Kadim güçler** (36 tane, çoğu bedelli): Bilge'nin görev ödülü. Ritimle değişenler `sim/powers.gd` içinde.
- Öğrenecek bir şey kalmayınca Şifa ya da +25 altın.

### Harita ve akış

- Türler: iskelet, goblin, kırmızı dev, **barutçu** (yaklaşınca ya da ölünce patlayan fıçı bırakır, sürüyü de yaralar), **kara büyücü** (8,5 m'den atar), seçkin, **Kara Şövalye** (5:30, ara boss), boss. Sayılar [game/data/enemy_types.gd](game/data/enemy_types.gd).
- **Dört harita** ([game/data/maps.gd](game/data/maps.gd)), her biri öncekinin kralı devrilince açılır:

| Harita | Dev yapı | Kral (10:00) |
|---|---|---|
| Kadim Avlu | Ulu Çeşme: halkasında 3 sn dur, herkes %50 iyileşir | Kemik Kral: yer sarsma, dikenler, kıymıklar |
| Kızıl Çöl | Mancınık: barut fıçısını taşı, 30 sn taş yağar | Kum Devi: yere gömülür, altından çıkar |
| Buz Mahzeni | İki Buz Rünü: sürüyü dondurur | Karakış Lichi: ışınlanır, çapraz buz hatları |
| Kül Kalesi | Yok, onun yerine ikinci evrede lav yükselir | Ejder Lordu: alev soluğu, meteorlar, hücum; iki evreli |

- Sıradan düşman ve devlerin canı haritaya göre 1 / 1,07 / 1,14 / 1,22 kat (`Maps.TOUGH`).
- Krallar: 200.000 can (haritaya göre 1 / 1,08 / 1,15 / 1,3 kat). 140 sn'de çıldırır, **75 sn sonra kıyamet** herkesi öldürür. Arada **kadim mühür** yanar: mavi çemberde 3 sn durmak %5 hasar verir ve 4 sn sersemletir.
- Engeller: haritaların anıtları (`Maps.SITES`) ve rastgele kayalar ([game/sim/terrain.gd](game/sim/terrain.gd)); ızgaranın her karesi kendine en yakın engeli bilir. Kimse içinden geçemez, düşman kenarından kayar, mermiler üstünden uçar.
- **On dalga**, her biri bir dakika: 51 sn dövüş, 9 sn nefes. Nefeste yenisi doğmaz, kalanlar dövüşmeye devam eder.
- Zaman çizelgesi [game/data/waves.gd](game/data/waves.gd): 10 kule (`TOWERS`), seçkinler 1:30'dan sonra her dakika, Kara Şövalye 5:30, çember ve goblin akınları.
- **Kuleler** ([game/sim/quest.gd](game/sim/quest.gd)), çemberinde 1,8 sn durunca başlar:
  - mavi, Komutan: 15 sn'lik destek (9 çeşit, [game/data/boons.gd](game/data/boons.gd))
  - sarı, Bilge: görev (sancak, işaret ateşleri, gülle yuvarlama, erzak, periler); ödül kadim güç
  - kızıl, Lanet: sınama (öldürme, kuşatma, zincirli çember, ölüm dalgası, karanlık, cellat); ödül ruh küresi, iki sandık, altın
- Yerde: kırılan sandıklar (üstüne yürü), iksir (yarısı yakındaki dostlara), mıknatıs, ejder ateşi, altın. Dört **can çeşmesi**, haritada yeşil artı.
- **Zorluk** ([game/data/difficulty.gd](game/data/difficulty.gd)): Macera, Zor, Kâbus. Sonraki, zaferle açılır.
- **Demirci** ([game/data/perks.gd](game/data/perks.gd)): 16 kalıcı güçlendirme, sonuncusu (Ruh Gücü) sonsuz. İade edilebilir.
- **Hedefler** (`Progress.DEEDS`): 30 tane; altın verir, 14'ü silah, pasif ya da yuva, 10'u kahraman açar. Kayıt `user://progress.cfg` (Windows'ta `%APPDATA%\Godot\app_userdata\Swarm Prototype`), exe'den ayrı durur: yeni sürüm aynı kaydı bulur, kimse yeniden kasmaz. **Bu klasörün adı `config/name`'den gelir:** oyunun adı değişirse eski kayıt taşınmalı. Botlar kayda dokunmaz ve her şeyi açık oynar, testler ayrı dosya kullanır.

## 5. Mimari

Ana fikir: **kurallar görüntüden tamamen ayrı.** `RunSim.tick(commands)` saniyede 60 kez çağrılır; aynı tohum ve aynı tuşlar her zaman aynı sonucu verir. Co-op, ekransız testler ve botlarla denge ölçümü bu sayede mümkün.

| Klasör | İçerik |
|---|---|
| `game/data/` | Denge sayıları ve metinler: düşmanlar, dalgalar, kartlar, sınıf bilgileri, takım zorluğu |
| `game/sim/` | Bütün kurallar. Node, çizim, girdi yok. `run_sim.gd` merkez; `horde.gd` sürü; `gear.gd` ortak silahlar; `bolts.gd` oyuncu mermileri; `enemy_shots.gd` düşman mermileri; `loot.gd`, `quest.gd` (kuleler), `structure.gd` (dev yapılar), `terrain.gd` (engeller), `powers.gd` (geçici güçler), `pets.gd` (golem, peri, iskeletler, totemler), `giants.gd` (seçkin ve şövalye vuruşları), `boss.gd` (dört kral); `hero.gd` ve on iki `*_hero.gd` |
| `game/net/` | Co-op: `host_session.gd`, `client_session.gd`, `snapshot.gd` (tüm durumu bayta çevirir), `wire.gd` (bayt düzeni), `link.gd` (ENet, oda kodu, UPnP), `beacon.gd` (arkadaşların odalarını bulma) |
| `game/view/` | Çizim: `run_view.gd`, `hero_view.gd`, `*_motion.gd` (animasyon), `character_rig.gd` (iskelet, model adları, canavar hareketlerini pişirme), `monster_motion.gd` (türe özel yürüyüş, vuruş, ölüm), `cape_motion.gd`, `models.gd` (silah ve eşya modelleri), `gear_view.gd`, `loot_view.gd`, `quest_view.gd`, `guide_view.gd` (komutan), `arena.gd` (haritalar, hava), `wildlife.gd` (haritada kımıldayan süsler), `class_view.gd` (ruh ejderi, ışık kalesi, yankı, notalar), `glory.gd` (ayaktaki halka ve kanatlar), `boss_view.gd` (yerdeki bütün uyarılar, kralların dikenleri), `sounds.gd`, efektler, `shaders/` |
| `game/ui/` | `look.gd` (yazı tipi, renk, simge, ortak çizimler), `hud.gd`, `build_panel.gd` (Tab), `tip.gd` (üstüne gelince açıklama), `talk.gd` (konuşmalar), `curtain.gd` (yükleme, zafer, ödül ekranları), `card.gd`, `overlay.gd` (oyun içinde kartlar ve duraklatma), `team.gd`, `progress.gd` (kayıt), `demo.gd` (kahraman sayfasındaki canlı sahne). İki tur arasındaki her şey tek ekranda: `stage.gd` (her karede yeniden çizilen, tıklanan alanları `area()` ile bildiren taban), `room.gd` (lobi, arkadaş listesi, kod), üstüne açılanlar `heroes_page.gd`, `places_page.gd`, `smith_page.gd`, `deeds_page.gd`, sonuçlar `report.gd` |
| `game/tests/` | Testler, bot, denge ölçümü |
| `game/tools/` | `bake_mixamo.gd`, `bake_models.gd` (Blender çıktısını `.res` yapar), `preview_models.gd` (modelleri hareket halinde resimler), `preview_pages.gd` (lobi sayfalarını ve sonuç ekranını resimler), `preview_motion.gd` (bir kahramanın bütün hareketleri), `preview_class.gd` (E ve R, sade ve evrimli), `preview_deaths.gd`, `preview_maps.gd` (tepeden, anıtlar, fırtına), `measure_frames.gd` |
| `tools/models/` | Bütün modellerin kaynağı: `sculpt.py` (araç takımı), `monsters.py`, `heroes.py`, `skins.py` (canavarların öteki haritalardaki kılıkları), `places.py` (haritalar), `sites.py` (anıtlar), `wild.py` (yer süsleri, duvar dışındaki büyük yapılar, kralların çitleri), `things.py` (eşya), `build.py` |
| `art/gemini/` | Gemini'nin ürettiği asıl görseller; `tools/make_grounds.py` bunları döşenebilir zemine çevirir |
| `tools/` | `make_sounds.py`: bütün sesleri ve müziği sıfırdan üretir (numpy ve ffmpeg gerekir) |
| `perf-test/` | İşi bitmiş hız ölçümü. Üstüne bir şey kurulmaz |

Performans için: sıradan düşmanlar node değil, paketlenmiş dizilerdir ve tür başına bir MultiMesh ile çizilir. Sürü 30 Hz düşünür, aradaki kareleri vertex shader doldurur. Boss da aynı dizilerde tek bir kayıttır (`Boss.INDEX`), bu yüzden bütün büyüler ona kendiliğinden işler.

Oyuncunun verdiği her hasar `RunSim.blast()` ya da `RunSim.blow()` üzerinden geçer: kudret, kritik ve kadim güçler orada çarpılır, hangi silahın ne kadar vurduğu `horde.tally`'ye yazılır (tur sonu tablosu ve denge ölçümü oradan okur). Oyunculara vuran her alan saldırısı `add_strike()` ya da `add_line()` ile önce yerde gösterilir.

Yeni ortak silah eklemek: `arsenal.gd`'ye kayıt, `gear.gd`'de `_use` dalı, `gear_view.gd`'de görünüş, iki simge (`<ad>.svg`, `<ad>_evo.svg`). Hedefle açılacaksa `Perks.LOCKS` ve `Progress.DEEDS`. `test_every_weapon` kademelerin ve evrimin gerçekten güçlendirdiğini denetler.

## 6. Kararlar ve nedenleri

- **Godot, Unity değil:** kullanıcı zaten Godot biliyor, dosyalar metin, komut satırıyla test edilebiliyor. Bu türde Unity'nin örnekleri daha güçlü olduğu için önce hız ölçüldü: 550 ve 1000 düşman rahat geçti, C++ gerekmedi. Klasik yöntem (düşman başına bir node) 550 düşmanda 28 FPS'e düştü.
- **Modeller betikle:** tek bir üslup, her an yeniden üretilebilir, lisans derdi yok, Tripo kredisi harcanmıyor. Boya köşelere işlendiği için doku dosyası ve UV gerekmiyor; bu kamera uzaklığında fark görünmüyor.
- **Co-op'ta yalnızca tuşlar gönderilir:** 600 düşmanın konumu yerine. Her bilgisayar oyunu kendisi hesaplar, oda sahibi tuşları sıraya koyar.
- **Bağlantı oda koduyla, Steam'siz:** kontrol edildiğinde kullanıcının modemi UPnP destekliyordu ve ortak olmayan bir internet adresi vardı. Bu yüzden **odayı kullanıcının kurması** en kolayı. Bağlantı kurulamazsa yedek plan Steam: GodotSteam GDExtension 4.24 (26 MB, Codeberg), test için uygulama kimliği 480. İndirmeden önce kullanıcıya sorulmalı.

## 7. Co-op nasıl çalışıyor

1. Arkadaş tuşlarını saniyede 60 kez gönderir. Oda sahibi herkesin tuşunu tek bir kareye yazar ve dağıtır. Geciken biri diğerlerini bekletmez.
2. Her bilgisayar kareleri sırayla oynar. Kayıp paketlere karşı onaylanmamış kareler yeniden gönderilir.
3. Saniyede bir parmak izi karşılaştırılır. Fark çıkarsa oda sahibi tüm durumu yollar (`repairs` sayacı). Testlerde bu sayı hep 0 olmalı.
4. Kendi karakterin, gecikme hissedilmesin diye biraz ileride çizilir (`ClientSession.lead`).
5. Kopan oyuncu aynı adla dönerse eski yerini alır. Oda sahibi çıkarsa oda kapanır (içeride biri varsa iki kez basması gerekir).
6. Tur bitince (`HostSession.over()`) oda sahibi herkesin son kareyi görmesini bekler (en çok 3 sn, geciken tüm durumu alır), sonra oda yeniden açılır: yeni biri girebilir, kahraman ve güçlendirmeler değişebilir, sonraki `start()` buradan başlar. Oyuncunun odadaki yeri iki tur arasında değişebilir; `main.gd` içindeki `seat`, o anki turdaki yerdir.

**Oda bulma** (`net/beacon.gd`): lobideki oyun 1,5 saniyede bir "oda var mı" diye sorar: bu bilgisayara, ev ağına (yayın adresi), Radmin ve Hamachi'ye, Tailscale'de çevrimiçi olan herkese (`tailscale status --json`) ve daha önce girilen odaların adreslerine. Açık odası olan, UDP 24670-24672'de dinler ve adı, kişi sayısını, haritayı, süreyi ve gizli sayıyı söyler. Hiçbir sunucu yoktur; internetten gelen yabancıya yanıt verilmez (`Beacon.near`), yanıt sorudan uzun değildir. Çağrı, sorana verilen yanıtın içindeki bir işarettir.
- Tailscale'de **paylaşılan makine** tek yönlüdür: paylaşılan kişi paylaşanın bilgisayarına ulaşır, tersi olmaz. Soruyu hep giren taraf gönderdiği için bu yeterli; ama odayı makinesini paylaşan açmalı.
- Aynı ağda olmayan arkadaş için kod yolu duruyor ("Kodla katıl ya da kod gönder").

Oda kodu 13 karakter: adres, kapı (UDP 24680) ve odanın gizli sayısı. Farklı sürümler birbirini reddeder; sürüm `project.godot` içindeki `config/version`. Zorluğu oda sahibi seçer; haritayı da o seçer; herkesin demirci güçlendirmeleri ve açtıkları odaya girerken gönderilir (`Perks.pack`) ve sınırları denetlenir (`Perks.clean`).

Takım kuralları: düşenin yanında 3 sn durunca kalkar (yarım can, 2 sn dokunulmaz). Yardım gelmezse 20 sn, her düşüşte 10 sn fazlası, en çok 60 sn; 0.15.0'dan beri düştüğü yerde kalkar (yalnızca lavın içindeyse bir arkadaşının yanında). Deneyim ve seviye takımındır, herkes aynı anda kart seçer; seçim 20 sn, sonra rastgele. Sandık ve görev ödülü de herkese aynı anda gelir. `RunSim.together()` bunu denetler.

## 8. Animasyonlar

- Kaynak: Mixamo'nun "Pro Sword and Shield Pack" ve "Pro Longbow Pack" paketleri (X Bot, T-pose, FBX, 30 fps). Zip'ler kullanıcının İndirilenler klasöründe. **Ham FBX depoya konmaz:** Mixamo hareketleri oyunda kullanmaya izin verir, ham dosyayı dağıtmaya vermez.
- Yeniden üretme: zip'leri ayrı klasörlere aç, sonra `--script res://tools/bake_mixamo.gd -- <kılıç klasörü> <yay klasörü>`. Sonuç `game/assets/motion.res`. Araç klasörün sonuna `list` yazılırsa hareketleri listeler.
- 16 kemikli kendi iskeletimiz var. Bacaklar koşu yönüne, üst gövde silaha göre hareket eder.
- Okçunun kolları koddan çözülür: sadaktan ok alma, takma, germe, bırakma ([game/view/archer_motion.gd](game/view/archer_motion.gd)).
- Vuruş anları kurallardan okunur. Kılıcın öne en hızlı geçtiği an hareketten ölçüldü (`slash_a` 0,63 sn, `slash_b` 0,61 sn); [game/tests/test_motion.gd](game/tests/test_motion.gd) bunu denetler.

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

## 10. Denge ölçümü

Araç: `python tools/measure.py <küme>`. Kümeler: `classes`, `maps`, `levels`, `kings`, `smith`, `party`. Seçenekler: `seeds=8 first=101 assist=0.35 heroes=0+3 perks=1 weapons=1 out=dosya.txt`. Tek tur için hâlâ `tests/balance.gd`.

`assist`, alınan hasarın ne kadarının geri verildiği. 0.65, kullanıcının "çok kolay" dediği sürümü 4'te 4 kazandığı için "iyi oyuncu" sayılıyor; ama **sürünün içinde duranları kayırır**. Sınıf karşılaştırırken 0, 0.35 ve 0.65'e birlikte bak. `assist=1` ile kimse ölmez ve saniyede alınan/verilen hasar tablosu çıkar: en az oynayan ölçü odur.

**Çapa:** kullanıcının onayladığı 0.6.0, bot ile 0.65'te büyücüde ortanca 6:13 (12 turda 1 zafer), okçuda 6:48 (0 zafer), savaşçıda 9:18 (11'de 2).

### 0.17.0 sonuçları (1 Ocak 2027)

Aynı tohumlarla 0.16.0 ve 0.17.0, demirci boş, Avlu, Macera:

| Ne | 0.16.0 | 0.17.0 |
|---|---|---|
| 3 kişi, 0,35, 20 tur (tohum 1-20) | 17 zafer | 11 zafer |
| 3 kişi, 0,65, 8 tur | 7 zafer | 6 zafer |
| On iki sınıf tek tek, 0,65, 36 tur | 31 zafer | 24 zafer |

Zorlaştı ama 0.15.0'dan (tek kişi 36'da 19) hâlâ kolay. Okçu ve Suikastçı tek başına üç turun hiçbirinde krala varamadı; sınıf başına üç tur azdır, yine de ilk bakılacak yer. Kimse kaçmadığı için öldürme üçte bir arttı, krala varanların seviyesi 3 kişide 50 → 55. `Waves.WORTH` bu yüzden düşürülmedi: düşürmek oyunu bir kez daha zorlaştırırdı. Zor gelirse önce `Difficulty.BLOWS`, kolay gelirse `WORTH`.

### 0.16.0 sonuçları (1 Ocak 2027)

Aynı tohumlarla 0.15.0 ve 0.16.0, demirci boş, Avlu, Macera:

| Ne | 0.15.0 | 0.16.0 |
|---|---|---|
| 3 kişi, 0,35, 8 tur | 3 zafer, ortanca 8:49 | 5 zafer, ortanca 11:30 |
| 3 kişi, 0,65, 8 tur | 7 zafer | 7 zafer |
| On iki sınıf tek tek, 0,65, 36 tur | 19 zafer | **31 zafer** |
| Savaşçı tek, 0,35, 12 tur | 9 zafer | 9 zafer |
| Paladin tek, 0,35, 12 tur | 8 zafer | 9 zafer |

Nefes alınca toplanan can ve bekleme süreleri **tek kişilik oyunu belirgin kolaylaştırdı**. Krala varanların seviyesi 2-3 düşük (3 kişide 51,8 → 48,7), öldürme sayısı üçte bir az. Ölçüm 7:50'deki kulenin 8:01'e alınmasından önceydi. 2, 4, 5 kişi, öteki haritalar ve zorluklar ölçülmedi. Kullanıcı kolay bulursa: `Waves.FIGHT` uzar ya da `TARGET` artar.

Kare süresi (1920x1080, Avlu, 8:40, RX 6700): ortanca 12,9 → 4,7 ms, %99'u 19,5 → 22 ms.

### 0.15.0 sonuçları (1 Ocak 2027)

Aynı tohumlarla 0.14.0 ve 0.15.0 yan yana, demirci boş, Avlu, Macera:

| Ne | 0.14.0 | 0.15.0 |
|---|---|---|
| 3 kişi, 0,35, 8 tur | 1 zafer, ortanca 5:41 | 3 zafer, ortanca 8:49; bir tur da kral %7 candayken kıyamet sayacıyla bitti |
| 3 kişi, 0,65, 8 tur | 6 zafer | 7 zafer |
| Savaşçı tek, 0,35, 12 tur | 7 zafer, saniyede 3,4 hasar aldı | 9 zafer, 1,6 |
| Paladin tek, 0,35, 12 tur | 4 zafer, saniyede 1,6 hasar | 8 zafer, 0,9 |

Paladin'e dokunulmadı: ondaki fark yalnızca yaratıkların %10 zayıflamasından, yani **tek kişilik oyun da belirgin kolaylaştı**. Savaşçı'nın kalkanının payı tek başına ayrılmadı; Meydan Okuma'nın arkadaşları kurtarması yalnızca testte denendi, turlarda ölçülmedi. 2, 4 ve 5 kişi, öteki haritalar ve zorluklar ölçülmedi. Saniyelik hasara bakarken kıyamet vuruşunu (900.000) ayıkla.

### 0.13.1 sonuçları (1 Ocak 2027)

Aynı tohumlarla 0.13.0 ve 0.13.1 yan yana, yardım 0,65, demirci boş, Avlu, Macera:

| Ne | 0.13.0 | 0.13.1 |
|---|---|---|
| Tek kişi, 12 sınıf, 60 tur | 27 zafer, medyan 9:19 | 28 zafer, medyan 9:59; 52 tur aynı uzunlukta |
| 2 kişi, 7 tur | 2 zafer | 3 zafer |
| 3 kişi, 7 tur | 3 zafer | 5 zafer |

Düzeltmeler tek kişilik zorluğu değiştirmedi. Takım biraz kolaylaşmış görünüyor (14 turda 5 zaferden 8'e): beklenen yön, çünkü haksız ölümler kalktı; ama 14 tur kesin konuşmaya yetmez. 4 ve 5 kişi ölçülmedi. Bu makinede 10 program yan yana 120 tek kişilik turu 7 dakikada oynar; beş kişilik tur 3 dakikayı geçer, `party` kümesine `limit=600` ver.

### 0.13.0 sonuçları (1 Ocak 2027)

Aynı tohumlarla 0.12.0 ve 0.13.0 yan yana oynatıldı. "Zafer" yüzdesi, parantezde tur sayısı.

| Ne | 0.12.0 | 0.13.0 |
|---|---|---|
| Eski dokuz sınıf, Avlu, 0.65 | %44, ortanca 9:58 (45) | %42, 8:53 (45) |
| Eski dokuz sınıf, Avlu, 0.35 | %23, 6:09 (90) | %18, 5:55 (90) |
| Eski dokuz sınıf, Avlu, 0.5 | %17, 6:31 (72) | %22, 6:13 (72) |
| Paladin, 0.35 | - | %44 (16) |
| Keşiş, 0.35 | - | %28 (18) |
| Ozan, 0.35 | - | %12 (8) |
| Savaşçı / Barbar, 0.35, kıyas için | %30 / %40 (10'ar) | %30 / %35 (20'şer) |
| Haritalar, on iki sınıf, 0.65 | - | Avlu %58, Çöl %25, Mahzen %42, Kale %33 (12'şer) |
| Takım 2 / 3 / 4 / 5 kişi, 0.65 | %29 / %43 / %43 / %43 (7'şer) | %29 / %43 / %57 / %86 (7'şer) |

Üç ölçü birlikte: eski dokuz sınıf 207'şer turda %26 (0.12.0) ve %25 (0.13.0) kazandı, haritaların yeni düzeni zorluğu değiştirmedi. Harita satırı Paladin son kez kısılmadan önce ölçüldü; takım satırı son kurallarla. Beş kişide 7 turun 6'sı kazanıldı (0.12.0'da 3'ü): yeni sınıflar kalabalık takımı kolaylaştırıyor olabilir, ama 7 tur bunu söylemeye yetmez; kısılmadı, insanların oynayışına bakılacak. Takım ölçerken `limit=500` ver, yoksa uzun turlar sayılmaz.

Yeni sınıfların ilk hali 0.35'te Paladin %88, Keşiş %75 idi. Keşiş'in yumruk hasarı ve hızı düştü. Paladin'i kalkanlarını kısmak indirmedi; **asıl sebep gürzün itmesiydi** (her vuruş kalabalığı 4 birim itiyordu, öteki dövüşçüler 1-1,5). İtme 1'e inince %81'den %44'e düştü.

### 0.9.1 sonuçları

| Ne | Sonuç |
|---|---|
| Büyücü, 0.65, 20 tur | ortanca 6:13, %10 zafer: 0.6.0 ile aynı |
| Sınıflar, 0.35 | Savaşçı %45, Rahip %38, Barbar %36, Suikastçı ve Druid %25, Okçu ve Şaman %12, Büyücü ve Nekromant 8 turda 0 |
| Haritalar, 0.65, 27'şer tur | Avlu %22, Çöl %33, Mahzen %26, Kale %22 |
| Zorluk, demirci yok | Macera %44, Zor %6, Kâbus %0 |
| Zorluk, demircinin yarısı | Macera %83, Zor %33, Kâbus %11 |
| Zorluk, demircinin tamamı | Macera %94, Zor %78, Kâbus %33 |
| Yeni oyuncu (her şey kilitli) | %17 |
| Krallar tek başına (50. seviye) | iadesiz %11-22, 0.65'te %11-44; dövüş 100-190 sn |
| Takım, 6'şar tur | 2 kişi %33, 3 kişi %33, 4 kişi %17, 5 kişi %50 |

Harita, zorluk, demirci ve takım satırları, yakın dövüşçülerin devlere ek hasarı son kez kısılmadan (Savaşçı 2,2 → 1,8, Barbar 2,0 → 1,6) ölçüldü. Zorluk satırlarının ilki `Maps.TOUGH`'tan önce, ama Avlu'da o çarpan 1.

### Taramada bulunup düzeltilenler

- **Tek vuruşta ölüm:** aynı anda inen çizgiler dipte üst üste binince üç kez vuruyordu (5:30'da 3 × 38). Artık aynı anda inenlerden yalnız en güçlüsü vurur (`_land_strikes`).
- **6. dakika duvarı:** 0.6.0'da olmayan Kara Şövalye ve kara büyücüler can kaybını bir dakikada üç katına çıkarıyordu. Şövalyenin sıradan vuruşu 26 → 17, özel vuruşu 24 → 20 ve 4 saniyede bir; büyücü 9 → 7 ve daha seyrek; düşman canı 4-7. dakikada %8 az.
- Kutsal Çekiç hasarın %33'ünü, Seken Gülle %30'unu yapıyordu, kısıldı. Baltalar, bıçaklar, peri, golem, bumerang ve zehirli iz güçlendi. Şimdi ortak silahların hiçbiri %25'i geçmiyor.
- Sınıflar: Büyücü'nün füzesi 3. kademede deler; Rahip, Suikastçı, Şaman ve Druid geç oyunda güçlendi; Barbar'ın ölümsüzlüğü seyrekleşti; iki yakın dövüşçünün devlere ek hasarı azaldı.
- Bot devlerden kaçmıyor, hazır evrim için uzaktaki sandığa gitmiyordu; ikisi de düzeltildi. **Önceki sürümlerin bot sayıları bu yüzden yenileriyle doğrudan kıyaslanamaz.**

### Bilinmesi gerekenler

- 6-8 turluk ortanca bir dakika oynar. Karar için en az 10 tur, son doğrulama için **yeni** tohum kullan (`first=`).
- Düşman canı `Waves.hp_scale` ile büyür; oyuncu gücüne dokunursan ilk ayarlanacak yer orası.
- Menzilli botlar görev yapmaktan kaçar (tur başına 1-2, yakın dövüşçüler 4-5), daha az sandık ve güç toplar. İnsanda fark küçük olabilir.
- Ölüm nedenini bulmak için iyi yöntem: `assist=1` ile bile ölen botun son tick'inde ona ne vurduğunu yazdırmak.

### Takım zorluğu ([game/data/party.gd](game/data/party.gd))

| Kişi | Düşman sayısı | Can | Hasar | Boss canı | XP bölünmesi |
|---|---|---|---|---|---|
| 2 | 1,63 | 1,9 | 1,42 | 2,3 | 1,6 |
| 3 | 2,25 | 2,9 | 1,7 | 3,7 | 2,05 |
| 4 | 2,8 | 3,8 | 1,92 | 5,2 | 2,45 |
| 5 | 3,25 | 4,6 | 2,1 | 6,8 | 2,7 |

Aynı anda en çok 700 düşman (0.15.0'da 950). Düşman sayıları 0.16.0'da %10 düştü, çünkü tek kişinin hedefi (`Waves.TARGET`) aynı oranda arttı; takımda sayı aynı kaldı. Daha az canavar öldüğü için kristaller 1,3 kat sayılır (`Waves.WORTH`).

## 11. Öğrenilen dersler

- **Çizilmeyen canavar hata vermez:** pişirilen ağda horde shader'ının okuduğu veri yoksa ekranda hiçbir şey görünmez, günlükte de tek satır çıkmaz. Yalnızca oyundan alınan resim gösterdi; artık `test_motion` denetliyor.
- **Ekran kilitliyken kare süresi ölçülemez:** pencere yüzeyi olmayınca kare 33 ms'ye sabitlenir, ekran kartı süresi 0 okunur. Karşılaştırma için bir `SubViewport`'a çizip resmini geri okumak işe yarar.
- **Oyundan film almak:** `--write-movie <dosya>.avi --fixed-fps 30` ekran dışındaki pencereyle de çalışır, sonra ffmpeg ile kesilir.
- Blender betiğinde yaprak gibi çok küçük parçalar için `blade` pahalıdır; `places.leaves` köşeleri doğrudan yazar.
- **Kalabalık çöküyor:** düşmanlar yalnızca birbirini iterse hepsi tek noktaya yığılır. Önü dolu olan ilerlemeyi bırakıp sıraya girmeli.
- **Geri itme gizli bir zırhtır:** savaşçının her vuruşu düşmanı itince kimse ona vuramıyordu (0.13.0'da Paladin'de yine oldu; yeni yakın dövüşçünün itmesi 1-1,5'i geçmesin). Can yenileme de küçük sayılarla bile çok güçlü.
- **Paketlenmiş diziler kopyalanmaz, olduğu gibi verilir:** görüntü `sim.bolts.buffer` ya da `horde.hits` içinde bir şeyi işaretlerse kuralların verisini bozar, co-op kayar. Önce `duplicate()`. 0.16.0'ı yaparken iki kez oldu; artık `test_motion` aynı turu görüntülü ve görüntüsüz oynatıp karşılaştırıyor.
- **Olaylar bir tick yaşar:** `hits`, `deaths`, `news` gibi listeler her tick başında temizlenir. Testte hasarı tick dışında verirsen ölüm olayı kaybolur.
- `StandardMaterial3D.vertex_color_is_srgb` bu makinede yüzeyde siyah çizgiler yaptı (4.7.2, RX 6700). Renk mesh üretilirken `srgb_to_linear()` ile çevriliyor.
- Kontrol düğümlerini kodla oluştururken `set_anchors_and_offsets_preset` kullan; `set_anchors_preset` boyutu sıfır bırakıyor.
- Sahneye eklenmeyen node (örneğin üye değişkende `GPUParticles3D.new()`) çıkışta "RID leaked" hatası verir.
- Ekransız pencerenin boyu 64x64. Tıklama testinde `push_input(olay, true)` kullan.
- `SceneTree` betiğinde ilk iş `await process_frame`; yoksa `_ready` çalışmaz. Hata veren betik kapanmaz, bu yüzden her çalıştırmaya `timeout` koy.
- Kapanışta çok sayıda "Unreferenced static string" hatası, süreç süre sınırına takılıp öldürüldü demektir.
- 2000 düşmanda ekran kartı süresi arada 15 ms'ye fırlıyor, nedeni bulunamadı. Oyunu 1000'in üstüne göre tasarlama.
- **`test_input` bir kez, bilgisayar meşgulken kahraman seçme adımlarında hata verdi;** arka arkaya üç tekrarda geçti, nedeni bulunmadı. Hata görürsen tek başına yeniden çalıştır, yine çıkarsa gerçek say.
- **itch.io'dan ücretsiz dosya:** sayfadaki `csrf_token` ile `<sayfa>/file/<upload_id>?source=view_game&as_props=1` adresine POST, yanıttaki `url` indirilir. İndirmeden önce dosya adı, kaynak ve boyutla sor.
- **Menü testleri aynı anda çalışırsa odalar birbirini bulur:** her test kendi oda adını versin (`name=`, `whose=`).
- **Gemini resmi almak:** pencereyi 1344x756 yap, resmi sayfanın üstüne tam boy koy, `zoom` ile bütün alanı al; PNG olarak `tool-results` içine düşer (1280x720).
- **YouTube videosunu hızlı taramak:** oynatıcının küçük resim şeritleri (storyboard) 10 saniyede bir kare verir; 5 saatlik video dokuz ekran görüntüsüne sığar.
- Dahili tarayıcıdan başlatılan indirme İndirilenler'e hemen düşmeyebilir; birkaç dakika sonra ortaya çıktı.

- **Üst üste binen uyarı alanları toplanmamalı:** yelpaze açan her saldırı dibinde katlanır.
- **Ölçü aletini de denetle:** botun körlüğü (devi goblin sanması) iki kez denge sorunu gibi göründü.
- **Ölümler her şeyden sonra sayılmalı:** `_collect_deaths` tick'in sonunda. Erken çağrılınca golem, peri ya da ejder ateşiyle ölenler (kral dahil) sayılmıyordu.
- **Kayanın kenarından kayma yönü** yanlışsa düşman geri itilir ve takılır; `test_maps_and_rocks` denetler.
- **Çok parlayan efekt oyunu kör eder:** toplamalı (blend_add) ve parıltılı yüzeyler üst üste binince ekran beyazlıyor. Büyük patlamalar ince halka, vuruş beyazlaması düşük tutuldu.
- `Couldn't get Vulkan surface capabilities (-13)` ekran kilitli ya da uykudayken her karede yazılır, 0.6.0'da da olur; oyunun hatası değil.
- **Sıfır uzunlukta normal bütün ekranı parlatır:** ince yaprakların karşılıklı köşeleri birbirini götürünce NaN çıkıyor, ışıma bunu beyaz topa çeviriyordu. `sculpted` ve `horde` shader'larının başındaki denetim bunun için, kaldırma.
- Gemini'de "İndir" uygulamanın kaydetme penceresini açar, onu ancak kullanıcı yanıtlar. Görseli büyütüp `zoom` ile almak kayıpsız 718 piksel verir; açılış canlandırması için 8 sn bekle.
- `skip=` ile atlanan ilk karede hasar sayıları beyaz kare görünür; oyunda olmaz, 0.9.1'de de vardı.
- Testte düşman oyuncuya yaklaşsın istiyorsan `bolt_wait = 1e6` ver: hasarı sıfır olan füze bile iter.

## 12. Bilinen sorunlar ve riskler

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

**Duruyor: kullanıcı şimdilik dokunma dedi** ("kart ve görünürlük kalır"); beş kişinin kolaylığına da arkadaşlarıyla oynamadan dokunulmayacak:

- **Kart duruşları:** turda 70-76 kez. Mıknatıs 4-10 ekranı art arda açar; kurulum 8:20-9:20 arası dolunca yalnızca "Şifa / +25 altın" için bile herkes durur.
- ~~Kalabalıkta kahraman kaybolur~~: kullanıcı 0.16.0'da istedi, düzeltildi (bölüm 2 ve "Efektler").
- **Beş kişi kolay:** düşman sınırına tur ortasında gelinir, sonra kişi başına düşman azalır. Sınır 0.16.0'da 700'e indi, beş kişi yeniden ölçülmedi.

### Öteden beri bilinenler

- Arada tek karelik takılma (en kötüsü 70-80 ms) görülebiliyor. Ekran eşitlemesi kapalıyken görülmedi, kesin nedeni bilinmiyor.
- Kamera açısı tahminle seçildi; Swarm'ın gerçek değerleri bulunamadı. Kullanıcı kamerayı beğendi.
- Oda bulma gerçek bir Tailscale paylaşımında denenmedi (yalnızca bu bilgisayarda, ayrı programlarla). Arkadaşın Windows Güvenlik Duvarı giden soruyu engellemez; oda sahibinin exe'ye verdiği izin yeni kapıları da kapsar, ama izin yeni indirilen dosya için yeniden sorulabilir.
- Farklı işlemcilerde kuralların bire bir aynı sonucu verdiği gerçek makinelerde doğrulanmadı. Fark çıkarsa düzeltme sistemi devreye girer.
- Exe imzasız: arkadaşlar SmartScreen uyarısı görür, oda kuran da Windows Güvenlik Duvarı izni görür.
- Godot 4.8 çıktı (10 Aralık 2026). 4.8.1'e kadar 4.7.2'de kalma kararı alındı. Kurulu Godot skill'leri 4.8'i hedefliyor.

## 13. Görsel yapı ve sıradaki işler

### Yön

`art/gemini/concept_court.jpeg` (önce ve sonra: `art/shots/once_sonra.jpg`): yumuşak boyalı, tıknaz, köşeli olmayan üslup. Kurallar: zemin karakterlerden sakin ve soluk; her türün silueti uzaktan ayrı; kahramanın kenarında kendi renginde ışık; vuruş, düşmanı beyaza değil kendi renginin parlağına çevirir; deneyim taşları turkuaz, mor ve altın (goblin ve çimen yeşilinden ayrı).

### Model hattı

1. `tools/models/*.py` Blender'da (ekransız) çalışır. Yumuşak parçalar mesafe alanlarının eritilmesiyle (`blob`, OpenVDB), sert parçalar düz ağla (`lathe`, `tube`, `blade`, `chunk`, `hull`, `sheet`). `finish()` köşelere gölge, yükseklik geçişi ve hafif leke işler.
2. Çıktı `.swm` dosyasıdır; `game/tools/bake_models.gd` onu `assets/models/<ad>.res` yapar. 188 model, 5,8 MB. Bir model yaklaşık 1 saniyede kurulur.
3. Eksenler oyununkiyle aynı: Y yukarı, yüz +Z, sağ el -X, silah elde +Z'ye uzanır.

**Kemikler:** 16 Mixamo kemiği + 5 ek kemik (`CharacterRig.WING_R, WING_L, TAIL, CAPE, HEM`; kanat, kuyruk, pelerin, etek), bunları kod oynatır.
- **Kahramanlar** aynı iskelet oranını (`CharacterRig.offsets`) paylaşmak zorunda, çünkü bütün hareketler ve okçunun kiriş hesabı ona göre. Yayın uçları elden (0, 0,29, ±0,72) uzakta kalmalı.
- **Canavarların** oranı serbesttir (`rig(...)`), modelin içinde `offsets` olarak saklanır; `MonsterMotion` hareketleri ona göre pişirilir. Yürüyüş 30, saldırı 24, ölme 20 kare; vuruş `EnemyTypes.WINDUP` anına denk gelir.
- Boyut: `finish(size=...)` hem ağı hem iskeleti ölçekler (kızıl dev 0,88).

**Haritalar** ([game/view/arena.gd](game/view/arena.gd) `ART`): iki doku (döşeme + üstünde biten ot, kum, kar ya da lav) `ground.gdshader`'da yüksekliğe göre karışır, taş araları önce dolar. Hangi yerin örtülü olduğu tek bir resimden (`patches`) gelir; ot ve çiçek de aynı resme göre dikilir. Kayalar (`rock_*`) kurallardaki daireyi doldurur. `decor_*` yolu kesmez, alçaktır. Güney duvarı alçaltılmıştır, yoksa önünde dövüşeni örter.

**Hız** (`measure_frames.gd`, 8:40'taki sürü, RX 6700, ekran eşitlemesi kapalı):

| Harita | Ortanca kare | %95 | En kötü | Ekran kartı | Üçgen (milyon) |
|---|---|---|---|---|---|
| Kadim Avlu | 3,2 ms | 6,8 ms | 30,2 ms | 2,5 ms | 3,43 |
| Kızıl Çöl | 3,7 ms | 7,4 ms | 12,3 ms | 2,4 ms | 2,95 |
| Buz Mahzeni | 3,7 ms | 7,0 ms | 9,6 ms | 2,6 ms | 2,99 |
| Kül Kalesi | 3,8 ms | 6,8 ms | 9,1 ms | 2,8 ms | 3,86 |

0.9.1'de ortanca 3,4 ms, ekran kartı 1,6 ms idi. Harita ve hareketlerin tur başında hazırlanması 0,12 sn.

Kahraman 3000-4100, sıradan düşman 1500-2150, dev 2750-3000, kral 1900-4100 üçgen.

### Efektler

[game/view/blasts.gd](game/view/blasts.gd) dört şeyden patlama kurar; her biri **tek çizim çağrısıdır** ve hareketini ekran kartı hesaplar, işlemci yalnızca doğduğu anı yazar (hız, boy, ömür, doğum, tür bir dönüşüm matrisinin içinde taşınır):

| Parça | Shader | Ne |
|---|---|---|
| top (`puff`) | `puff.gdshader` | gürültüyle şişen küre: akkor, sonra çatlaklarında ateş kalan kül, sonra delik deşik olup biter. Saydam değil, sıralama istemez |
| kıvılcım (`streak`) | `streak.gdshader` | hızlandıkça uzayan iğne; yerçekimi verilirse düşen kor |
| dalga | `flash.gdshader` | yere yayılan yırtık halka ve ilk anda ortada yıldız (`Effects.flash`) |
| iz (`scar`) | `scar.gdshader` | yerde kalan is, buz ya da toz; damarları kısa süre parlar |

- Renkler 11 türde, `shaders/tones.gdshaderinc` (sıra `Effects.TONES` ile aynı). Gürültü `assets/vfx/noise.png`, `tools/make_noise.py` üretir.
- **Kahraman görünür kalmalı:** saniyede en çok 5 tam patlama (`FULL_PER_SECOND`), 2 m'den küçükler yalnızca halka ve kıvılcım, kahramanın 2,6 m yakınında toplar küçülür, 27 m'den uzaktaki çizilmez. Meteor, kule ve dev ölümleri (`always`) sınıra takılmaz.
- **Sakin efektler (0.16.0):** `shaders/calm.gdshaderinc` her efekt shader'ına girer. Tek bir genel değer okur, `fray`: kendi kahramanının ekrandaki yeri ve ortalığın ne kadar kalabalık olduğu (`RunView.loud()`, 0-1; vuruş, patlama ve mermi sayısından, yavaşça değişir). `softer(renk)` kalabalıkta parlaklığı ve doygunluğu düşürür, `leave(yer)` kahramanın üstünde efekti açar, `thins_out()` aynısını saydam olmayanlar için noktalayarak yapar. Düşmandan gelen kırmızı uyarılar buna girmez, tam parlar; kendi çemberlerimiz (`ours` 1) soluk kalır.
- Saniyede en çok 4 parlama halkası, 5 yıldırım, 36 hasar sayısı (en büyükleri), 1,5 ışık. Kar yağar gibi beyazlayan vuruş parlaması kalabalıkta onda birine iner.
- **Ölçüldü** (üç evrimli kişi, 9:30 kalabalığı ve 10:30 kral dövüşü; ekranın saniyede 3'ten çok belirgin parlayan payı): kalabalıkta %54 → %11, kralda %39 → %10. Çok parlak alan %29 → %4 ve %29 → %7. Ölçü WCAG'in kaba bir benzeri (parlaklık farkı 0,2); gerçek bir epilepsi sınaması değil, **oyun fotosensitif epilepsi için güvenli diye tanıtılmasın**.
- Kılıç izi, ejder nefesi, yıldırım, yanan yer ve zehir aynı üslupta: düz renkli iki üç kademe, sert kenar, gürültüyle yırtılma. Toplamalı (blend_add) bulanık ışık kullanma, açık zeminde beyazlıyor.
- Efektlere bakmak için `tools/preview_fx.gd`: her efektin doğumundan sonuna yedi karesi.
- Bedeli (Kadim Avlu, 8:40, aynı tur): ortanca kare 3,4 → 3,7 ms, ekran kartı 2,4 → 2,5 ms, %99'u 7,9 → 10,5 ms.

### Bozulmaması gerekenler

- Görsel iş `view/`, `ui/`, `assets/`, `tools/models/` ve shader'larda kalır. `sim/` içine dokunulursa denge ve co-op etkilenir. Çarpma yarıçapı 0,45 x `EnemyTypes.SCALE`; model bundan çok büyük ya da küçük görünmemeli.
- Kamera (`RunView.CAMERA_OFFSET`, 45° görüş) ve karakter hızı onaylı. Karakterler ekranda küçük: ayrıntıdan çok siluet, renk ayrımı ve okunaklılık önemli.
- Vuruşun ekrandaki anı kurallardaki anla aynı kalmalı: `tests/test_motion.gd`. Kılıç hareketi değişirse ölçülen saniyeler (bölüm 8) yeniden ölçülmeli.
- Yerdeki uyarı alanları (kırmızı) her zeminde görünmeli.
- Hız: hedef 550 düşmanda 60 kare (16,6 ms). Zayıf ekran kartlarında denenmedi. Ölçüm `measure_frames.gd` ile, oyun tek başına çalışırken.

### Araçlar

- **Blender:** `mcp__Blender__*`. Açık değilse kullanıcı genel CLAUDE.md'sinde nasıl açılacağını yazmış.
- **Cascadeur:** içinde bir betik sunucusu var, `http://127.0.0.1:8765`. 31 Aralık'ta açıktı ve `GET /health` yanıt verdi; betik çalıştırmak denenmedi.
  - Cascadeur açık ama sunucu yanıt vermiyorsa menüden `MCP.Start script server`; kapalıysa `CASCADEUR_MCP_AUTOSTART=1` ortam değişkeniyle başlat.
  - `POST /run` ile `{"code": "...", "scene": "...", "timeout": 30}` gönderilir. Önce `GET /` ile kılavuzu, sonra `C:\Program Files\Cascadeur\resources\scripts\python\scripts\mcp\script_server\docs\` içindeki `operations.md` ve `traps.md` dosyalarını oku; Cascadeur'u çökerten çağrılar orada yazıyor.
  - Claude Code'a MCP olarak kayıtlı değil, HTTP ile kullanmak için kayıt gerekmez.
  - 31 Aralık'ta kullanıcının başka projesinden `itme.casc` açıktı. Yeni sekmede çalış, `scene` alanını mutlaka ver.
  - Hazır iskelet şablonları arasında Mixamo var. Hareketi Mixamo kemik adlarıyla FBX olarak çıkarırsan `tools/bake_mixamo.gd` aynı yoldan pişirebilir. Araç `motion.res`'i baştan yazar: yeni hareketi `WANTED` listesine ekle ve **bütün** FBX klasörlerini birlikte ver. Cascadeur'dan gelen FBX ile henüz denenmedi.
- **Gemini ve Flow:** yerleşik tarayıcıdan. Kavram çizimi, doku, menü arka planı için uygun; iskeletli 3D model vermez.
- **Mixamo zip'leri** İndirilenler'de duruyor (`Pro Sword and Shield Pack.zip`, `Pro Longbow Pack.zip`); içinde henüz kullanılmayan hareketler var.
- Tripo kredi harcar ve onay listesinde değil, önce sor.

### Görselde kalanlar (kullanıcıyla konuşulmadı)

- **Kullanıcının izlenimi:** okunaklılık, renkler, parlaklık, devlerin boyu.
- Komutan'ın kuleleri, kaya ve sandıklar dışındaki eşyalar her haritada aynı.
- Efektlerde eski kalanlar: hayalet süvariler, kutsal halka.

### Görsel iş dışında bekleyenler

- Kullanıcının ayrıntılı oynayış izlenimi: hangi silahlar zayıf ya da baskın, ekran fazla kalabalık mı, görevler anlaşılıyor mu, sesler rahatsız ediyor mu.
- Bağlantı sorunu çıkarsa Steam; daha zengin müzik ya da seslendirme.

### Güncelleme ve hesap

**Güncelleme (yapıldı, 1 Ocak 2027).** `net/updater.gd` işi yürütür, `net/pieces.gd` exe'yi parçalara ayırır, `ui/update_page.gd` ekranı çizer.

- Oyun açılınca GitHub'ın son yayınındaki `version.json`'a bakar (giriş, anahtar, API sınırı yok). Yeniyse ve oyuncu lobide yalnızsa kendiliğinden başlar; "Şimdi değil" denirse sağ altta "Güncelle" düğmesi kalır. Lobide 15 dakikada bir, bir arkadaşın odası daha yeniyse dakikada bir yeniden bakar. Odadaki kimseyi odadan çıkarmaz.
- Exe 2700 parça sayılır (motor 64 KB'lık bloklar, paketteki her dosya ayrı; dosyaların md5'i Godot'nun paket dizininde hazır durur). `pieces.bin` yeni exe'nin parça listesidir. Aynı olanlar eldeki exe'den kopyalanır, yalnızca farklılar yayındaki exe'den aralık isteğiyle (`Range`) indirilir. Ölçülen: yalnızca sürüm numarası değişince 86 KB, birkaç betik değişince 0,2-0,4 MB, tamamı 137 MB.
- Sonunda bütün dosyanın sha256'sı tutmalı; tutmazsa bir kez baştan tamamını indirir, yine tutmazsa vazgeçer. Çalışan exe'nin adı `.old` yapılır, yenisi yerine konur, oyun kendini yeniden açar ve eskisini siler. Her hatada eski oyun olduğu gibi kalır.
- Adres sabittir; `version.json` içindeki sürüm yalnızca rakam ve nokta olabilir. İmza yok: GitHub hesabına giren biri arkadaşlara kötü bir exe gönderebilir (elle indirmede de öyleydi). Kullanıcının hesabında iki adımlı doğrulama açık olmalı.
- **Öğrenilen:** `HTTPRequest.use_threads` açıkken cevap vermeyen bir sunucu `cancel_request` içinde bütün oyunu donduruyor; kapalı tut. `OS.get_cmdline_args()` `--headless`'i vermez, yeniden açılan deneme kopyası ekrana pencere açar.
- **Denendi:** 59 denetim (bozuk bayt, yarım inme, susan sunucu, yanlış sağlama, vazgeçme, internetsiz), gerçek iki exe ile baştan sona (`tests/update.sh`), gerçek GitHub'dan parça indirme (4 MB 1,5 sn). Yayından sonra "0.12.9" diye derlenen bir kopya gerçek GitHub yayınından kendini 11 saniyede 0.13.0 yaptı ve yeniden açıldı. 0.13.1 çıkınca yayındaki 0.13.0 exe'si de gerçek GitHub'dan 10 saniyede güncellendi. **Denenmedi:** başka bilgisayar, virüs programlarının kendini değiştiren imzasız exe'ye tepkisi.

**Hesap (istendi, başlanmadı):**

- **Hesap, sunucu ister:** kayıt başka bilgisayarda da dursun diye internette bir yer gerekir. Aday Firebase: ücretsiz planı kart istemiyor, günde 20 bin yazma ve 50 bin okuma yetiyor; Supabase'in ücretsiz planı bir hafta az kullanılınca duruyor. Projeyi kullanıcı açmalı (hesap açmak ve şifre girmek bize yasak). Şifre oyunda ya da bizde saklanmaz, yalnızca giriş anahtarı. Var olan `progress.cfg` ilk girişte hesaba taşınmalı, internet yokken oyun yine çalışmalı. Kayıtları oyuncunun bilgisayarı yazdığı için hile önlenmez; arkadaş arasında sorun değil.

## 14. Araştırma özeti

- Swarm 17 Temmuz - 19 Ağustos 2024 arasında, baştan dört haftalık planlanmış bir etkinlikti. Geri döneceğine dair duyuru bulunamadı. "Süresiz uzatıldı" haberleri büyük olasılıkla ARAM: Mayhem moduyla ilgili.
- Swarm'ı farklı kılanlar: elle ya da otomatik nişan, karaktere özel E ve R, haritada ele geçirilen kuleler, bedelli güçlendirmeler, 15. dakikada boss, co-op.
- Riot'un teknik yazısı: yaklaşık 550 aktif düşman sınırı, tek ortak yol haritası, darboğaz parçacıklar, 4 kişide 8 kat ağ trafiği. <https://www.riotgames.com/en/news/the-tech-behind-swarm>
- Yakın rakipler: Into the Swarm (demosu var), The Spell Brigade, Royal Revolt Survivors, Zotenhold.
- Steam'de satılırsa: 100 dolar başvuru ücreti; oyuncunun gördüğü yapay zekâ üretimi içerik (örneğin Tripo modelleri) bildirilmeli.
- Tripo'nun ücretsiz planındaki çıktılar ticari kullanıma uygun değil.
