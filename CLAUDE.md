# Swarm prototipi

Yukarıdan bakılan 3D sürü hayatta kalma oyunu; MMORPG sınıfları, 1-5 kişi. Godot 4.7.2, GDScript.

**Yeni sohbete başlarken:** oyun üzerinde çalışacaksan önce [handoff.md](handoff.md) dosyasını oku: son durum, süren iş, açık konular ve hangi konunun `notlar/` içindeki hangi dosyada olduğu. `notlar/` dosyalarını topluca okuma, yalnızca işine yarayanı aç. Kalıcı kurallar buraya, durum handoff.md'ye, ayrıntı ve ölçümler `notlar/`'a yazılır.

**Her adımdan sonra handoff.md'ye kaydet.** Kullanıcının kuralı (1 Ocak 2027). Bir istek birkaç adımsa sonunu bekleme: her adım bitince ne istendiğini, ne yapıldığını, neyin denendiğini ve neyin kaldığını bölüm 2'deki "Süren iş" altına yaz. Sohbet özetlenirse ya da yarıda kalırsa bir sonraki oradan sürdürebilmeli. İş bitince o notları toparla, geçersiz kalanı düzelt; sürüm yayınlanınca bir önceki sürümün özetini `notlar/gecmis.md`'ye taşı, handoff.md 20 KB'ı geçmesin.

## Kullanıcıyla çalışma

- Türkçe ve sade yaz. Ne değişti, oyunda nasıl görünür, ne denenmedi: açıkça söyle.
- Onaylananlara istenmeden dokunma: sürü bölümünün zorluğu, karakter hızı, kamera.
- Aşağıdaki görsel araçlar onaylı. Bunların dışında bir yerden dosya indirmeden ya da kredi harcayan araç (Tripo) kullanmadan önce sor. Çok ajanlı çalışma (ultracode) yalnızca kullanıcı isterse.
- Dengeyi botlarla ölç ama son söz kullanıcının oynayış izlenimi.
- Her teslimde testleri çalıştır, yeni sürümü derle ve çalıştırma komutunu ver.

## Görsel iş için onaylı araçlar

Kullanıcı 31 Aralık 2026'da söyledi: bilgisayarında **Blender, Cascadeur ve Google Gemini Pro üyeliği** var; "görsel, video, 3D model, animasyon neye ihtiyacın varsa kullan, ben onaylıyorum." Karakter, harita, animasyon ve efekt işinde bunları kendiliğinden kullan, her seferinde sorma.

- **Blender 5.3:** `mcp__Blender__*` araçları. Model, iskelet, doku, render, dışa aktarma.
- **Cascadeur 2026.3.2:** `C:\Program Files\Cascadeur\cascadeur.exe`. Hareket yapmak ve düzeltmek için. Kendi betik sunucusu var, nasıl kullanılacağı [notlar/gorsel.md](notlar/gorsel.md) içinde.
- **Google Gemini Pro:** yerleşik tarayıcıdan gemini.google.com (görsel, doku, kavram çizimi) ve flow.google.com (video). API anahtarı değil; ek kredi satın alma.
- Blender ve Cascadeur'da kullanıcının başka projesi açık olabilir ("Ogrenen Asker Oyunu"). Önce ne açık diye bak, onun sahnesini değiştirme, kaydetme ya da kapatma; yeni sahnede çalış.
- Üretilen her dosyanın nereden geldiğini `CREDITS.txt`'ye yaz. Gemini görsellerinin aslı `art/gemini/` içinde durur (kullanıcı istedi, onay sorma).

## Kurallar

- Oyun `game/` içinde. `perf-test/` bitmiş bir ölçüm, üstüne bir şey kurma.
- Oyun içi metinde `haste` "saldırı hızı", `speed` "koşma hızı" diye geçer. "Tempo" ve tek başına "hız" yazma: arkadaşları tempo'nun ne olduğunu anlamadı.
- "Swarm" yalnızca çalışma adı. Riot isimleri, görselleri, sesleri, harita düzenleri kullanılmaz. Oyun içi metin Türkçe.
- `game/sim/` bütün kuralları tutar; node, girdi, çizim içermez. `RunSim.tick(commands)` saniyede 60 kez, oyuncu başına bir `PlayerCommand` ile ilerler.
- **Oda dağılmaz:** iki tur arasındaki her şey (`ui/room.gd` ve üstüne açılan sayfalar) odayı kapatmadan çalışır. Kahraman, güçlendirme ya da kilit değişince odaya bildirilmeli (`_send_perks`, `set_hero`), yoksa sonraki tura işlemez.
- **Kayıt sürümler arasında yaşar:** `config/name`, güçlendirme ve hedef `id`'leri değişmez; yeni kayıt alanı eskisini okuyabilmeli (`test_saves_outlive_versions`).
- **Geçmiş turlar** (`ui/past.gd`): bir tur adlarla (kahraman, silah, güç `id`'si) yazılır ve sonuç ekranına `Past.revive` ile geri verilir. Sonuç ekranına yeni bir sayı eklersen `Past.note` ve `revive`'a da ekle; `test_layout` gidiş dönüşü denetler.
- Ekranda kimin çevresi göründüğü `RunView.eye()`'dir, `local_slot` değil: düşen oyuncu arkadaşını izleyebilir. Kameraya, sese ya da oka bağlı yeni bir şey `eye()` kullanır.
- `game/view/` ve `game/ui/` kuralları yalnızca okur. Tek istisna `Gems.dirty`. Kalıcı kayıt yalnızca `ui/progress.gd` içinde; botlar ona yazmaz, testler `Progress.path`'i değiştirir.
- Denge sayıları `game/data/` içinde: silah, yetenek, evrim ve pasifler `arsenal.gd`, düşmanlar `enemy_types.gd`, zaman çizelgesi `waves.gd`, haritalar `maps.gd`.
- **Kaynak video** (kullanıcı verdi): Swarm'ın baştan sona oynanışı, dokuz karakter ve üç zorluk, 5 saat 43 dakika: <https://www.youtube.com/watch?v=2M40lXKoj3k&t=19835s>. Bir mekaniğin, ekranın ya da görünüşün orada nasıl olduğu merak edilince buraya bak. Hızlı tarama: oynatıcının küçük resim şeritleri.
- Swarm'daki her mekaniğin bizdeki karşılığı [analiz.md](analiz.md) içinde. Bir mekanik eklemeden önce oraya bak, ekleyince güncelle.
- Sesler `tools/make_sounds.py` ile üretilir, elle ses dosyası koyma. Hangi olayın hangi sesi çaldığı `view/sounds.gd`.
- Hasar veren yeni bir şey `RunSim.tick` içinde `_collect_deaths`'ten önce çalışmalı, yoksa öldürdükleri sayılmaz. Kartların değiştirmediği başlangıç değerleri `sim/player_state.gd` ve `sim/*_hero.gd` içinde.
- **Geri itme** (0.20.0, kullanıcı beğendi): düşmanı yerinden savuran büyük vuruş `Horde.hurl()` ile olur (halka için `damage_wave()`). Kullanıcının kuralı: her düşman ömründe bir kez savrulur, boss'lar hiç (`EnemyTypes.THROW` 0). Uçan ya da yatan düşman (`clip == Horde.THROWN`) vurmaz ve itilmez; devlere yeni bir hamle yazarken bunu da denetle.
- **Havaya kaldırma** (0.21.91, Barbar; kullanıcı istedi: "geri itme her yaratık için bir kere, havaya kaldırma her vuruşta"): `Horde.toss()` kaldırır, `send()` ilk vuruşta geri fırlatır sonrakinde kaldırır ve öleni uçurur, `heave()` yayın içindeki herkese bunu yapar. `aloft[i] > now` olan havadadır: vurmaz, itilmez. Devler zıplar (`EnemyTypes.LIFT`), kara şövalye ve boss kalkmaz. Kaldırma güçlü bir savunmadır (havadaki vuramaz); başka sınıfa verirken dengeyi ölç.
- **Otomatik nişan vuruşun ortasında dönmez** (0.22.0, kullanıcı şikâyet etti): hedefi `RunSim._take_aim` seçer, silah kalkarken seçer ve bırakmaz. Silahı ağır olan sınıf ne kadar önce kaldırdığını `Hero.windup(p)`, ne kadar sürüklendiğini `Hero.drag(p)` ile söyler (`test_heavy_auto_aim`).
- **Kendi gövdesi olan sınıflar** (Barbar iri, Büyücü küçük; 0.22.0): sıradaki sınıfa geçerken örnek onlardır, tarif notlar/gorsel.md sonunda. Öldürdüğünün nasıl gittiği (`ışığa dağılma`, `yanma`) `Arsenal.ENDS`'te.
- **İki hasar türü** (0.21.0, kullanıcı istedi): her silahın, E'nin ve R'nin türü `Arsenal.type()`; türün çarpanını `Sockets.forge` `horde.force` tablosuna yazar, `Horde.damage` `horde.source`'a bakıp kendisi uygular: elle bir daha çarpma. Yeni ortak silah fizikselse `Arsenal.STEEL`'e yazılır (yazılmazsa hata vermeden yetenek hasarı sayılır), yeni sınıfın türü `Arsenal.HERO_TYPE` içindedir; rengi `Look.HARM`, yazısı `Arsenal.TYPES`.
- **Artılar ve eksiler** `data/traits.gd` içinde; seçim ekranındaki satırlar `Traits.lines` ile gerçek sayılardan çıkar, elle yazılmaz. Koşma hızı herkeste aynıdır.
- **Taşlar** (`data/stones.gd`, `sim/sockets.gd`): kalıcıdır, E'ye 3, R'ye 3 takılır. Kayıtta adla, ağda `KEYS` içindeki sırayla durur: sıra değişmez, yeni taş sona eklenir. E ya da R'nin verdiği her hasar o yeteneğin kendi adıyla verilir (`blast`, `add_zone`'da ad; ötekilerde `horde.source` ya da `bolts.source`): taşlar vuruşu bu addan tanır (`Horde.part_of`), başka adla vuran parçada sessizce işlemez ve hiçbir test bunu yakalamaz. E ya da R'nin **sonradan** vurduğu her şey (iniş, tuzak, totem, ikinci dalga) `p.area` ve `p.lasting` yerine `Sockets.wide(p, parça)` ve `Sockets.long(p, parça)` okur (`test_starstone_reaches_what_comes_later`). Yavaşlatan ve tutan, vurmadan önce yavaşlatır, yoksa aytaşı onu görmez. Taşların kaydı ayrı dosyadadır (`Progress.stones_path()`): eski sürümler ana kaydı baştan yazıp bilmediğini atar. Herkese kendi taşı düşer; oyuncudan oyuncuya fark eden bir düşme ekleme.
- **Yeni taş** ayrıca `Stones.CALLS` (hangi silahı ve pasifi sık getirir), `MEASURE` ve `Sockets.gave` (ne kazandırdığı), vuruşu çarpıyorsa `Horde.GIVERS` içinde yer ister. **Yeni sınıf** üç yatkın pasif ister (`Traits` `calm`); E'si ve R'si `Stones`'taki listelere bakılarak yerleştirilir (`HOLDS` yavaşlatan ya da tutan, `BITES` ve `NO_BITE` hasarın çoğu ya da azı, `NO_ROOM` büyüyecek alanı yok, `CHANGES` kahramanı bir süre değiştiren R). Süren bir R `Sockets._running`'e de yazılır, yoksa Yıldıztaşı onda yalnızca ilk anda işler; `test_starstone_reaches_what_comes_later` listesine elle eklenir. Kahramanı dokunulmaz yapan yeni bir E ya da R `Stones.SHELTERS`'a girer, yoksa üç taşla hiç ölmez. Kalkan veren kod `p.shield` yerine `p.bare()` ile hesaplar: inci öteki kalkanların üstünde durur.
- **Bekleme süresi resmin üstünde yazar** (kullanıcı istedi): savaştaki silah kutusu `Look.weapon()`, kararma ve saniye `Look.cooling()`. E'nin dolma hızı `p.recovery(Stones.E)`, R'ninki `p.recovery(Stones.R)`'dir (taşlar yüzünden farklı olabilirler), yalnızca `p.haste` değil. Yeni silahın `every` değeri 2 saniyeden uzunsa kendiliğinden sayı gösterir.
- Oyuncunun verdiği hasar `RunSim.blast()` ya da `blow()` üzerinden geçer (kudret, kritik, hasar dökümü). Oyunculara vuran alan saldırısı `add_strike()` ya da `add_line()` ile önce yerde gösterilir.
- Oyuncuya vuran her şey `hurt_player(oyuncu, miktar, bare, sebep)` üzerinden geçer ve sebebini söyler; sebebin adı `data/perils.gd` içinde olmalı ("Seni düşüren: ..."). Zırhın işe yaramadığı hasarda `bare` verilir, zırh elle eklenmez. Yaratıkların genel gücü `data/difficulty.gd` içinde: `HEALTH` ve `BLOWS` (`bare` hasara işlemez). Testte tam bir sayı vurdurmak için `struck()`.
- Haritadan gelen hasarın (mühür, fıçı, Mancınık, Komutan) da bir sahibi ve adı vardır: `horde.source` vurmadan hemen önce yazılır, `0. oyuncu` kimsenin yerine geçmez.
- Yeni sınama ya da görev tek kişiyle değil takımla da denenir (`trial()`, `tests/test_sim.gd`): uzaktaki arkadaş ve aynı anda birden çok kişinin vurulması 0.10.0-0.13.0 arasında böyle gözden kaçtı.
- Can çalan her şey `p.steal(miktar, kaynak, an, taşan)`, can veren her şey `p.heal(miktar, kaynak, veren)`, kalkan `p.shield_to()`, dokunulmazlık `p.shelter()` üzerinden geçer; yoksa sonuç ekranındaki savunma dökümünde görünmez. Kaynak adı `Arsenal.LIST`, `Boons.LIST` ya da `Care.LIST` içinde olmalı (sınıf pasifi `Care.PASSIVE`). Oyuncunun can barı `Look.life` ile çizilir; dolan can `p.mended`'den okunup barın yanında yeşil yazar (`Hud._mend_numbers`), başka yerde yeniden yazma.
- Oyuncular her zaman bir listedir. Düşmanların kalıcı `uid`'si vardır.
- Deneyim ve seviye takımındır: deneyim veren her şey bütün oyunculara (kopmuş olana da) aynı miktarı verir, yoksa seviyeler kayar ve herkes birbirinin kart seçmesini bekler. Tek oyuncuya fazladan kart seçtiren bir şey takım oyununa koyma. `RunSim.together()` bunu denetler.
- Sıradan düşmanlar paketlenmiş dizidir, MultiMesh ile çizilir, 30 Hz düşünür. Onlara node ya da fizik gövdesi verme.
- Kime saldırılacağını seçen yeni bir dev ya da boss hamlesi `sim.prey()` kullanır, `nearest_player()` değil; yoksa Savaşçı'nın Meydan Okuma'sına kanmaz. Sıradan canavarlarda bunu `Horde.tick`'in `lures` dizisi yapar.
- **Kral dövüşü** (0.19.0): 10:00'da sürü biter, `RunSim._cross()` takımı `sim.throne`'a geçirir, orada yaratık doğmaz. Kralın hamleleri ve şartları `data/kings.gd`, üç faz `sim/boss.gd`, şartlar `sim/rite.gd` (1-5 kişiyle yapılabilmeli; yapılamazsa bedeli canın payıdır), yerdeki tehlikeler `sim/hazards.gd`. Kralı ölçerken bota `lag=0.5` ver: kusursuz bot hiç vurulmaz.
- Boss aynı dizilerde tek kayıttır (`Boss.INDEX`) ve tür listesinin sonunda kalmalı; devler (seçkin, şövalye) hemen önünde.
- On sekiz sınıf var. Bir sınıf = `sim/` içinde durumsuz bir `Hero` alt sınıfı (silah, pasif, E, R), metni `data/hero_info.gd`, silahı, E ve R'si `data/arsenal.gd`, simgesi `assets/icons/hero<no>.svg`, modeli `tools/models/heroes.py` ya da `newcomers.py` (adı `CharacterRig.HEROES` içinde), hareketi `view/*_motion.gd` (`HeroMotion.of`), kendine özgü çizimi `view/class_view.gd` ya da `craft_view.gd`. Her sınıfın kendi pasifi olur. E'si birikebilen sınıf `charge_top` ve `charges` kullanır; E'nin kullanıldığı `p.casts`'tan okunur. Gövdesi, boyu ve ağırlığı kendine ait sınıfın örneği Barbar'dır ([notlar/gorsel.md](notlar/gorsel.md), son bölüm). Yeni sınıf ayrıca `Bolts.HERO_KIND`, `HeroInfo.KEYS`, `Progress.DEEDS` (nasıl açılacağı), `tests/bot.gd` ve `shoot_<ad>` sesi ister.
- Ham Mixamo FBX dosyalarını projeye koyma. Dışarıdan alınan her şeyi (simge, yazı tipi) `CREDITS.txt`'ye yaz.
- Modeller elle düzenlenmez: `tools/models/*.py` değişir, Blender `.swm` yazar, Godot `assets/models/*.res` yapar (komutlar aşağıda). Boya köşelerdedir (sRGB, alfa = parlama) ve malzeme `Models.painted()`.
- **Harita kare değildir** (0.19.0, kullanıcı istedi): dış çizgi `Maps.SHAPES`, kurallarda `Terrain.edge()` (içeride eksi, dışarıda artı) ve `keep()`; "harita 50 m" diye bir sayı kullanma. Canavarlar çizginin dışındaki `gates` noktalarından doğar. **Her harita tek açık alandır** (0.20.0, kullanıcı istedi): içinde delik, uçurum, köprü, koridor ya da ayrı ada olmaz, yaratık haritanın içinden çıkmaz; `test_outlines` 24 m'lik bir topu her yere yuvarlar. Yeni harita ayrıca `Maps.SITES`, `THRONES`, `Structure`, `Kings.LIST`, `Arena.ART`/`HOURS`, yedi canavar kılığı (`tools/models/kin.py`) ve harita sayfasında yer ister.
- **Haritaların anıtları** (`Maps.SITES`): model `tools/models/sites.py`, yolu kesen daireler `maps.gd`. İkisi birlikte değişir, daireler arasında en az 1 m boşluk kalır; `test_maps_and_rocks` sürünün aralarından geçtiğini dener. Yollar, meydanlar ve çiçek yerleri `Arena.ART`, günün vakitleri `Arena.HOURS`, kral fırtınası `Arena.STORM` içinde; yerdeki kırmızı uyarılar hepsinde okunmalı.
- Sıradan canavarların kılığı haritaya göre değişir (`tools/models/skins.py`, ad `<tür>_<harita>`), türlerin rengi kalabalıkta birbirinden ayrı kalmalı. `CharacterRig.monster_mesh(tür, harita)` seçer; pişirilen ağda horde shader'ının verisi yoksa canavar hiç çizilmez, `test_motion` bunu yakalar.
- Yeni süs, ışık ya da büyük ağ eklerken `view/quality.gd`'ye de bak: "Hafif" görüntüde (lobideki anahtar, `Progress.rich`) kapanmalı ya da azalmalı.
- Haritada kımıldayan süs (kelebek, kuş, çalı, lav kabarcığı, savrulan kar) `view/wildlife.gd` içindedir, ekran kartı oynatır, kurallara dokunmaz.
- Duvarın dışındakiler ve `decor_*` yolu kesmez; içerideki süsler 0,35 m'yi geçmesin. Kameraya yakın (güney) duvar alçak kalsın.
- **Dalgalar:** 51 sn dövüş, 9 sn nefes (`Waves.FIGHT`, `RunSim.resting()`). Nefeste yalnızca yenisi doğmaz; kalanlar dağılmaz, dövüşmeye devam eder (kullanıcı 0.17.0'da istedi). Kendi küçük sahnesini kuran her şey (test, önizleme, kahraman sayfası) `sim.tides = false` der. Yeni akın ya da lanet kulesi dövüşe denk gelsin (`test_waves`).
- **Yeni efekt shader'ı `calm.gdshaderinc` içerir:** rengi `softer()`, kahramanı örtebilecek olan `leave()` ya da `thins_out()` ile geçer. Arkadaşınki kendininkinden soluk olur. Düşmanın kırmızı uyarıları sakinleştirilmez. Hızlı yanıp sönen bir şey koyma.
- **Renk kimin vurduğunu söyler** (`view/sides.gd`, kullanıcı 0.18.0'da istedi): kırmızı yalnızca düşmanın; dost efekti sarı, yeşil, mavi, turkuaz ya da mor olur, ateşi de altın sarısıdır. Kırmızı uyarılar bizim yer efektlerimizin üstüne çizilir. `test_motion` renkleri denetler.
- **Her olayın sahibi vardır:** kuralların çizime verdiği her şey (`bursts`, `zaps`, `novas`, `hits`...) `by` taşır: oyuncu, `RunSim.FOE` ya da `RunSim.NOBODY`. Çizen kod `sides.hides(by)` diye sorar, çünkü oyuncu Tab'dan arkadaşının efektlerini kapatabilir. Rahip'in iyileştirme alanı ve Paladin'in kalesi kapalıyken de görünür.
- Kurallardan alınan paketlenmiş diziyi (`hits`, `bolts.buffer`) değiştirmeden önce `duplicate()`: kopya gelmez, kuralların verisi bozulur.
- Efektler `view/blasts.gd` ile: patlama başına düğüm ya da `GPUParticles3D` açma. Yeni patlama = `sim.bursts` türü + `GearView.BURST_KIND` rengi. Kalabalıkta kahraman görünür kalmalı.
- Arayüz çizimi `ui/look.gd` ve `ui/stage.gd` üzerinden; uzunluğu bilinmeyen yazı `say_in()` ile. Yeni sayfa `tests/test_layout.gd`'ye eklenir. Üstüne gelince açıklanan simge `Look.note()` ile bildirilir (kimin olduğu `Look.whose`), kutuyu `Tip.over()` çizer; yeni kaynakların metni de olmalı. Kahraman sayfasındaki canlı sahne `ui/demo.gd`: kendi dünyası ve kendi `RunSim`'i vardır, lobiye, ağa ve kayda dokunmaz. Boyalı resimler `assets/art/` (aslı `art/gemini/`), yüzlerin yeri `Look.FACES`. Başlık yazı tipi elle çizilirken "i" noktasını kaybeder; `Look.words` bunu düzeltir.

### Co-op'u bozmamak için

Her bilgisayar oyunun tamamını kendisi hesaplar, ağdan yalnızca tuşlar geçer. Bu yüzden:

- `sim/` ve `data/` içinde `sin`, `cos`, `atan2`, `angle_to`, `rotated`, `from_angle`, `pow`, genel `randf`/`randi` ve saat **kullanma**. Yerine `Exact` ve sim'in kendi rastgele üreticileri.
- Yeni durum, `Snapshot`'ın ulaşabildiği bir nesnenin değişkeni olmalı.
- Arkadaşlara verilen her sürümde `game/project.godot` içindeki `config/version` değerini artır.
- **Oyun kendini günceller** (`net/updater.gd`): arkadaşların eski sürümü yeni yayını kendisi indirir. Exe adı (`SwarmPrototype.exe`), yayın etiketi (`v0.13.1`), `version.json` ve `pieces.bin` biçimi bu yüzden değişmez; değişirse eski sürümler güncellenemez.
- Ağdan gelen baytlar yabancıdan gelebilir: önce uzunluğu denetle, asla nesne çözme.

## Komutlar

Godot PATH'te değil:
`G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"`

`game/` içinden, `$G --headless --path .` ile. Yeni kopyada önce `--import`. Her çalıştırmaya `timeout` koy; hata veren betik kendiliğinden kapanmaz.

| Ne | Komut |
|---|---|
| Kurallar (on iki parçada, 45 sn; 12 sonuç satırı gelmeli, eksik parça `FAIL` yazar) | `sh tests/test_sim.sh` |
| Tuşlar, menüler (sonu "0 failed") | `--script res://tests/test_input.gd` |
| Hareket ile kural uyumu | `--script res://tests/test_motion.gd` |
| Ağ, kötü hatta 5 oyuncu (üç parçada, 17 sn) | `sh tests/test_net.sh` |
| Lobi sayfalarında yazılar taşıyor mu (penceresiz, altı parçada, 50 sn) | `sh tests/test_layout.sh` |
| Oda dağılmadan iki tur, kodsuz giriş (`repairs 0`, herkeste aynı `might of all`) | `sh tests/rounds.sh [kişi] [saniye]` |
| Shader'lar (`SHADER ERROR` ara) | `--script res://tests/compile_shaders.gd` |
| Gerçek oda, ayrı programlar (`repairs 0` ve `somebody idle 0` olmalı; sınamalar 2:35 ve 5:10'da gelir, kart seçimleri araya girdiği için ikisini de görmek 450 saniye ister) | `[HEROES="mage priest" STONES=2 MAP=0 SEED=4 PORT=24700] sh tests/room.sh [saniye] [kişi] [gecikme] [kayıp]` |
| Güncelleyici, kendi küçük sunucusuyla (17 sn) | `--script res://tests/test_update.gd` |
| Gerçek bir exe'nin kendini güncellemesi (`same file: yes`, `left over: 0`, `asked again: yes`) | `sh tests/update.sh <eski exe> <yeni exe'nin klasörü>` |
| Elle oynanan tur: emir ver, gör, yine emir ver (1-5 kişi, alt ajanlar için de) | `sh tests/play.sh <klasör> start heroes=mage+priest seed=5 map=0 [stones=2 builds=ruby.onyx.-/opal.pearl.garnet+...] [nowindow]`, sonra `sh tests/play.sh <klasör> "1 3; 2 follow 1; run 20"`, `look 1`, `quit` |
| Tek bir kral dövüşü, geç fark eden botlarla: süre, kim ne kadar vuruldu, hangi şart tuttu | `--script res://tests/king.gd -- <harita> <kahraman> <lag 0.5> <tohum> [kişi] [zorluk]` |
| Kral dövüşü gerçek odada, herkes kralın başında başlar (`repairs 0`) | `[STONES=3] sh tests/kings.sh [harita 0-8] [saniye] [kişi] [seviye]` |
| Denge taraması (kökten) | `python tools/measure.py classes seeds=8` (ayrıca `maps`, `levels`, `kings`, `smith`, `party`; `maps=0+4`, `lag=0.5`, `stones=1-3` taşlarla) |
| Kurulumlar birbirine ne kadar benziyor: aynı sınıf, başka taş, başka sınıf (pencere ve dövüş yok, 20 sn) | `--script res://tests/variety.gd -- [pick=first/bot] [runs=12]` |
| Tek tur ya da boss | `--script res://tests/balance.gd -- seed=2 skill=2 assist=0.65 hero=1 map=0 level=0 boss_level=40` |
| Derleme | `--export-release Windows build/SwarmPrototype.exe` |
| Yayın dosyaları (her derlemeden sonra yeniden) | `--script res://tools/make_release.gd -- build/SwarmPrototype.exe` |
| Model kurma (kökten, Blender) | `blender -b --factory-startup -P tools/models/build.py -- <klasör> [ad ...]` |
| Modeli oyuna alma | `--script res://tools/bake_models.gd -- <klasör> [ad ...]` |
| Tek bir kural testi | `--script res://tests/test_sim.gd -- only=maps` |
| Modele bakma (`--headless` olmadan) | `--script res://tools/preview_models.gd -- <resim.png> near mage king_ice` |
| Efektlere bakma (pencereyle) | `--windowed --resolution 1280x960 --script res://tools/preview_fx.gd -- <klasör> [map=0] [fire meteor ...]` |
| Bir kahramanın bütün hareketleri (pencereyle) | `--script res://tools/preview_motion.gd -- <klasör> [back] monk bard` |
| Yeni sınıfların E ve R'si, sade ve evrimli (pencereyle) | `--windowed --resolution 1280x900 --script res://tools/preview_class.gd -- <klasör> [map=0] paladin` |
| Taşların efektleri ve düşüşü (pencereyle) | `--windowed --resolution 1280x900 --script res://tools/preview_stones.gd -- <klasör> [hero=mage] [part=r] [fall king throne crowd ruby opal ...]` |
| Kıyamet Çanı'nın sürüyü savurması (pencereyle) | `--windowed --resolution 1280x720 --script res://tools/preview_hurl.gd -- <resim.png> [map=0] [dead] [twice] [near] [people=2]` |
| Bir kahramanın tek vuruşu kare kare, oyunun kamerasıyla: ağırlık, donma, duruş (pencereyle) | `--windowed --resolution 1280x720 --script res://tools/preview_weight.gd -- <klasör> [run] [every=2] [haste=1] [film] [leap] [wrath] [rank=6] [tough] paladin barbarian rogue` |
| Canavarların ölümü (pencereyle) | `--script res://tools/preview_deaths.gd -- <resim.png> [light/burn] [thrown] grunt brute` |
| Bir sınıfın vuruşu, E'si ve R'si kare kare (pencereyle) | `--windowed --resolution 1280x720 --script res://tools/preview_weight.gd -- <klasör> [leap/wrath] [run] [auto] [tough] [rank=6] [zoom=0.3] [every=3] barbarian mage` |
| Kral dövüşü, her şart ve hamle (pencereyle) | `--windowed --resolution 1600x900 --script res://tools/preview_throne.gd -- <klasör> map=4 [people=3] [here rite0 move3 done cross]` |
| Yeni haritaların dev yapıları ve kenardan gelen sürü (pencereyle) | `--script res://tools/preview_structures.gd -- <klasör> [4 5 6 7 8]` |
| Haritalar: tepeden, her anıt, duvar dipleri, fırtına (pencereyle) | `--windowed --resolution 1280x720 --script res://tools/preview_maps.gd -- <klasör> [hour=0-2] [0 1 ... 8]` |
| Lobi sayfalarına bakma (pencereyle) | `--windowed --resolution 1920x1080 --script res://tools/preview_pages.gd -- <klasör> [lobby places history past report5 guard5 tips live mage bard ...]` (`tips`: imleç simgelerin üstünde) |
| Zemin dokuları (kökten) | `python tools/make_grounds.py`, sonra `--import` |
| Kare süresi (pencereyle, tek başına) | `--script res://tools/measure_frames.gd -- bot god seed=2 skip=520 map=0` |

Resim çekmek için `--headless` olmadan: `-- bot seed=2 skip=150 gear=axes6,frost3 shots=<klasör> every=1 quit=8`. Görsel bir iş yaptıysan resme mutlaka bak; testlerin görmediği hataları hep orada bulduk.

**Yayın** (yalnızca kullanıcı isteyince): sürümü artır, derle, `make_release.gd` çalıştır, sonra üç dosya birlikte: `gh release create v<sürüm> build/SwarmPrototype.exe build/version.json build/pieces.bin`. Biri eksikse arkadaşların oyunu güncellenmez. Yayın herkese kendiliğinden gider; önce `tests/update.sh` ile bir öncekinden geçişi dene. Yayından sonra bir öncekinin kopyasını gerçek GitHub'dan da dene: `<kopya.exe> --headless -- update=https://github.com/gsahin96/swarm-prototype/releases progress=user://test_progress_update.cfg bot join=-` (`update=` olmadan bot hiç güncellenmez), bitince kopyayı kapat.

- Bağımsız testleri aynı anda çalıştır. Hız ölçümlerini tek başına yap, yoksa sonuç yanıltır.
- Bu bilgisayarda kullanıcının başka Godot süreçleri olabilir ("beylikler" projesi). Yalnızca kendi başlattığını kapat.
- Oyun açıkken derleme exe'nin üstüne yazamaz; önce açık mı diye bak.
- Ana sahneyi (`main.tscn`) bir betikle açarken önce `Progress.path`'i değiştir ve `beacon`'ı durdur (`process_mode = DISABLED`). `tests/update.sh` bunun için `bot join=-` ile açar: lobide bekler, ağa hiçbir şey sormaz. Yoksa kullanıcının adıyla gerçek bir oda açılır ve arkadaşları görür (1 Ocak 2027'de oldu).
- Oyundan çıkış hep `main.gd::_ask_quit` üzerinden sorulur (lobideki çarpı, pencerenin çarpısı, Alt+F4); botlar sormadan kapanır.
- Oyun tam ekran açılır. Kullanıcı bilgisayarda bir şey izliyor ya da "ekran açma" dediyse pencere açan hiçbir şey çalıştırma; testlerin hepsi `--headless` çalışır.
