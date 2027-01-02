# Görsel yapı: modeller, haritalar, efektler, araçlar

Eskiden handoff.md'deydi. Görsel iş yapmadan önce oku.

## 13. Görsel yapı ve sıradaki işler

### Yön

`art/gemini/concept_court.jpeg` (önce ve sonra: `art/shots/once_sonra.jpg`): yumuşak boyalı, tıknaz, köşeli olmayan üslup. Kurallar: zemin karakterlerden sakin ve soluk; her türün silueti uzaktan ayrı; kahramanın kenarında kendi renginde ışık; vuruş, düşmanı beyaza değil kendi renginin parlağına çevirir; deneyim taşları turkuaz, mor ve altın (goblin ve çimen yeşilinden ayrı).

### Model hattı

1. `tools/models/*.py` Blender'da (ekransız) çalışır. Yumuşak parçalar mesafe alanlarının eritilmesiyle (`blob`, OpenVDB), sert parçalar düz ağla (`lathe`, `tube`, `blade`, `chunk`, `hull`, `sheet`). `finish()` köşelere gölge, yükseklik geçişi ve hafif leke işler.
2. Çıktı `.swm` dosyasıdır; `game/tools/bake_models.gd` onu `assets/models/<ad>.res` yapar. 188 model, 5,8 MB (0.19.0 ile 365, 12 MB). Bir model yaklaşık 1 saniyede kurulur.
3. Eksenler oyununkiyle aynı: Y yukarı, yüz +Z, sağ el -X, silah elde +Z'ye uzanır.

**Kemikler:** 16 Mixamo kemiği + 5 ek kemik (`CharacterRig.WING_R, WING_L, TAIL, CAPE, HEM`; kanat, kuyruk, pelerin, etek), bunları kod oynatır.
- **Kahramanlar** aynı iskelet oranını (`CharacterRig.offsets`) paylaşmak zorunda, çünkü bütün hareketler ve okçunun kiriş hesabı ona göre. Yayın uçları elden (0, 0,29, ±0,72) uzakta kalmalı.
- **Canavarların** oranı serbesttir (`rig(...)`), modelin içinde `offsets` olarak saklanır; `MonsterMotion` hareketleri ona göre pişirilir. Yürüyüş 30, saldırı 24, ölme 20 kare; vuruş `EnemyTypes.WINDUP` anına denk gelir.
- Boyut: `finish(size=...)` hem ağı hem iskeleti ölçekler (kızıl dev 0,88).

**Haritalar** ([game/view/arena.gd](../game/view/arena.gd) `ART`): iki doku (döşeme + üstünde biten ot, kum, kar ya da lav) `ground.gdshader`'da yüksekliğe göre karışır, taş araları önce dolar. Hangi yerin örtülü olduğu tek bir resimden (`patches`) gelir; ot ve çiçek de aynı resme göre dikilir. Kayalar (`rock_*`) kurallardaki daireyi doldurur. `decor_*` yolu kesmez, alçaktır. Güney duvarı alçaltılmıştır, yoksa önünde dövüşeni örter.

**Hız** (`measure_frames.gd`, 8:40'taki sürü, RX 6700, ekran eşitlemesi kapalı):

| Harita | Ortanca kare | %95 | En kötü | Ekran kartı | Üçgen (milyon) |
|---|---|---|---|---|---|
| Kadim Avlu | 3,2 ms | 6,8 ms | 30,2 ms | 2,5 ms | 3,43 |
| Kızıl Çöl | 3,7 ms | 7,4 ms | 12,3 ms | 2,4 ms | 2,95 |
| Buz Mahzeni | 3,7 ms | 7,0 ms | 9,6 ms | 2,6 ms | 2,99 |
| Kül Kalesi | 3,8 ms | 6,8 ms | 9,1 ms | 2,8 ms | 3,86 |

**0.19.0 ile 0.18.0 karşılaştırması** (ekran kilitliyken: 1920x1080 bir `SubViewport`'a çizip geri okuma süresi, 8:40): Avlu'da ikisi de 7,20 ms (üçgen 5,74 → 5,93 milyon); yeni haritalar Gök Adaları 7,24 ms, Kızıl Katedral 7,44 ms. Yavaşlama yok. Pencereyle, ekran açıkken ölçülmedi.

0.9.1'de ortanca 3,4 ms, ekran kartı 1,6 ms idi. Harita ve hareketlerin tur başında hazırlanması 0,12 sn.

Kahraman 3000-4100, sıradan düşman 1500-2150, dev 2750-3000, kral 1900-4100 üçgen.

**Yeni haritalar (0.19.0):** zemin artık kare değil. `view/outline.gd` kuralların çizgisini (`Terrain.edge`) izler: duvarlı haritada duvar parçaları çizgiye dizilir, kenarı boşluğa bakan haritada (kale, ada, liman, çark) uçurum yüzü iner. Zeminin içinde delik yok (0.20.0), o yüzden delikle ilgili kod da kalktı. Canavarlar çizgiyi geçerken shader onları zıplatır ya da aşağıdan tırmandırır (`horde.gdshader`: `shape`, `crossing`; `Arena.let_in`). Dev yapıların kımıldayan parçaları `Arena._stir`. Her kralın ayrı meydanı `Maps.THRONES`.

**Altı kahramanın renkleri:** mor tonlar kırmızıya kaymasın diye ton 0,76'nın altında tutulur (`Sides.is_ours`); `test_motion` 12 tonu da denetler. Kan Lordu'nun kanı bu yüzden mordur, kırmızı yalnızca düşmanındır.

### Efektler

[game/view/blasts.gd](../game/view/blasts.gd) dört şeyden patlama kurar; her biri **tek çizim çağrısıdır** ve hareketini ekran kartı hesaplar, işlemci yalnızca doğduğu anı yazar (hız, boy, ömür, doğum, tür bir dönüşüm matrisinin içinde taşınır):

| Parça | Shader | Ne |
|---|---|---|
| top (`puff`) | `puff.gdshader` | gürültüyle şişen küre: akkor, sonra çatlaklarında ateş kalan kül, sonra delik deşik olup biter. Saydam değil, sıralama istemez |
| kıvılcım (`streak`) | `streak.gdshader` | hızlandıkça uzayan iğne; yerçekimi verilirse düşen kor |
| dalga | `flash.gdshader` | yere yayılan yırtık halka ve ilk anda ortada yıldız (`Effects.flash`) |
| iz (`scar`) | `scar.gdshader` | yerde kalan is, buz ya da toz; damarları kısa süre parlar |

- Renkler 12 türde (sonuncusu 0.19.0'ın kan moru), `shaders/tones.gdshaderinc` (sıra `Effects.TONES` ile aynı); 9. tür (`Blasts.FOE`) düşmanın kırmızısıdır, bizimkilerden hiçbiri kullanmaz. Gürültü `assets/vfx/noise.png`, `tools/make_noise.py` üretir.
- **Kahraman görünür kalmalı:** saniyede en çok 5 tam patlama (`FULL_PER_SECOND`), 2 m'den küçükler yalnızca halka ve kıvılcım, kahramanın 2,6 m yakınında toplar küçülür, 27 m'den uzaktaki çizilmez. Meteor, kule ve dev ölümleri (`always`) sınıra takılmaz.
- **Sakin efektler (0.16.0):** `shaders/calm.gdshaderinc` her efekt shader'ına girer. Tek bir genel değer okur, `fray`: kendi kahramanının ekrandaki yeri ve ortalığın ne kadar kalabalık olduğu (`RunView.loud()`, 0-1; vuruş, patlama ve mermi sayısından, yavaşça değişir). `softer(renk)` kalabalıkta parlaklığı ve doygunluğu düşürür, `leave(yer)` kahramanın üstünde efekti açar, `thins_out()` aynısını saydam olmayanlar için noktalayarak yapar. Düşmandan gelen kırmızı uyarılar buna girmez, tam parlar; kendi çemberlerimiz (`ours` 1) soluk kalır.
- **Dost ve düşman renkleri (0.18.0):** kural `view/sides.gd`, denetim `test_motion` (`red_is_for_enemies`, `everything_has_an_owner`). Düşman kırmızısı: uyarı çemberleri ve çizgileri (`render_priority` 6, ateşimizin altında kalmaz), kara büyücünün mermisi, kralların patlaması, dikeni ve kıymığı. Dost: ateş altın sarısı, gölge mavi-mor, yıldız lavanta. Sınıfların arayüzdeki rengi (`tone`) aynı kaldı; dünyadaki ışıkları `HeroInfo.glow()`. Canavarların kendi rengi (kırmızı dev, seçkin) değişmedi. `softer()` artık doygunluğu daha az düşürür, yoksa renkler birbirine karışıyor.
- Saniyede en çok 4 parlama halkası, 5 yıldırım, 36 hasar sayısı (en büyükleri), 1,5 ışık. Kar yağar gibi beyazlayan vuruş parlaması kalabalıkta onda birine iner.
- **Ölçüldü** (üç evrimli kişi, 9:30 kalabalığı ve 10:30 kral dövüşü; ekranın saniyede 3'ten çok belirgin parlayan payı): kalabalıkta %54 → %11, kralda %39 → %10. Çok parlak alan %29 → %4 ve %29 → %7. Ölçü WCAG'in kaba bir benzeri (parlaklık farkı 0,2); gerçek bir epilepsi sınaması değil, **oyun fotosensitif epilepsi için güvenli diye tanıtılmasın**.
- Kılıç izi, ejder nefesi, yıldırım, yanan yer ve zehir aynı üslupta: düz renkli iki üç kademe, sert kenar, gürültüyle yırtılma. Toplamalı (blend_add) bulanık ışık kullanma, açık zeminde beyazlıyor.
- **Geri itme (0.20.0):** uçuş dördüncü canavar hareketidir (`MonsterMotion.thrown`, `Horde.THROWN`; ölen için aynı kareler, `HURLED`). Havadaki yay ve takla `horde.gdshader` içinde: canavara göre kimi süzülür, kimi takla atar, kimi döner; iri ve seçkin takla atmaz (`tumble`), ne kadar yükseldikleri `RunView.HOP`. Dalga `peal.gdshader` (yerde halka ve alçak duvar), yere düşünce toz `GearView._thuds` (Hafif görüntüde az). Bakmak için pencereyle: `--windowed --resolution 1280x720 --position 4000,3000 --script res://tools/preview_hurl.gd -- <resim.png> [map=0] [dead] [twice] [near] [people=2]`, tek tek türler için `preview_deaths.gd -- <resim.png> thrown grunt brute`.
- **Taşlar (0.21.0):** [game/view/stone_view.gd](../game/view/stone_view.gd). Küçük vurgular iki çizim çağrısıdır: zerre (`mote.gdshader`: pırıltı, kabarcık, kıymık, yumuşak ışık) ve yerdeki ince halka (`stonering.gdshader`); hareketlerini ekran kartı yapar. Ayaktaki yeşim halkası `jade`, inci kabuğu `sheen`, düşen taş `stone`. Yakutun alevi ve opalin girdabı `GearView`'da, çakmaktaşı kıymıkları mermilerle çizilir. Kırmızı taşlar kırmızı parlamaz (`LIGHTS`): o renk düşmanın. Düşen taş devin içinden sıçrar, havada durur, sahibine uçar (toplam 2,3 sn, kartlar açıkken bekler). Bakmak için `tools/preview_stones.gd` (`fall`, `king`, `throne`, `crowd`).
- **Taş resimleri:** tek sayfa Gemini'den (`art/gemini/stones.jpeg`), `python tools/cut_stones.py` yirmi webp'ye keser. Parlayan taşların kenarında koyu iz kalmasın diye eşikleri ayrı (`GLOWING`).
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

## Ağırlık, donma, duruş (0.21.90 denemesi, 0.22.0 ile yayında)

Paladin, Barbar ve Suikastçı'da. Barbar 0.21.91'de baştan yapıldı (sonraki bölüm). Yalnızca görüntü: saldırı hızı, hasar ve koşma hızı aynı (`test_motion`: aynı dövüş donmayla ve donmasız aynı gider).

- **Sınıfın ağırlığı** `HeroMotion` alanlarında, `_init` içinde verilir; vermeyen sınıf eskisi gibi oynar. `turn` dönüş hızı (Paladin 8, Barbar 12, Suikastçı 30; vuruş anında en az 18, yoksa savurma yanlış yere bakar), `spring` üst gövdenin yayı (x saniyedeki salınım, y 1 ise hemen oturur, küçükse hedefi aşıp döner), `steps` adım sayısı (azsa adım uzar, ayak kaymaz), `tread` basarken çökme, `hold` silahın saplandığı süre. Yay geç kalır: savurma `EARLY` kadar erken başlar.
- **Kahramanın donması:** `_felt()` vuruştan sonra geçen süreyi kola yavaş gösterir, `follow` bitince yetişir; sonraki vuruş gecikmez. İki vuruş arasının onda birini geçmez. Kimseye değmeyen vuruş donmaz (`bites`). Bacaklar koşmaya devam eder, bıçak izi de bekler.
- **Canavarın donması:** süre `Arsenal.HEFT` (1/60 sn). Canavarın 20 sayısı dolu olduğu için 17. sayının (klip uzunluğu) **kesrinde** taşınır: `Horde._feel` yazar, `horde.gdshader` okur. 17. sayıyı okuyan yeni kod `floor` almalı. Aynı canavar 0,3 sn içinde ikinci kez donmaz; devler ve krallar en çok 2 kare, yoksa hamleleri geç görünür.
- O sürümde yapılmadı: vurulan yöne göre eğilme ve düşme, yeni ses, kamera sarsıntısı, öteki on beş sınıf.

## Barbar: gövdesi kendine ait ilk sınıf (0.21.91 denemesi, 0.22.0 ile yayında)

Öteki sınıflara geçerken örnek budur.

- **Kendi iskeleti:** `tools/models/heroes.py` `rig(hip, spine, chest, head, shoulder, lift, upper, fore, leg, thigh, shin, lean)` eklem yerlerini değiştirir, ağın `offsets` bilgisine yazılır; oyun `CharacterRig.hero_skeleton(places)` ile aynı iskeleti kurar. Hareket, kol uzunluğunu `HeroMotion.joints`, `upper_arm`, `fore_arm`'dan okur; sayıyı elle yazma. Vermeyen sınıf eski iskeleti kullanır.
- **Boy** `HeroMotion.size` (Barbar 1,42): çizimi, can barının yerini (`HeroView.tall()`) ve kalkanı büyütür; kurallardaki gövde, isabet ve koşma hızı değişmez. `room`, silahı içine alan yarıçap: arkadan gösteren sarı gölge (`behind.gdshader` `clear`) kendi silahını göstermesin.
- **Savuruş** (`view/barbarian_motion.gd`): iki el sapta, balta bir sağdan bir sola gider. Yön kuralın `way`'idir (`p.strikes`), çizim kendi sayısını tutmaz; yoksa balta bir yana, ölüler öbür yana gider. Balta menzille büyür (`axe`, en çok 1,4); ağzı yere gömülmesin diye büyüdükçe daha yatık durur.
- **Canavarın yerden kalkması** ayrı bir sayı değildir: 8. sayı (`b[k+7]`, yerdeki yüksekliği) `kalkış anı + süre/2` taşır, yüksekliği `horde.gdshader` bulur. Yükseklik en son eklenir (`raise`); vuruş eğilmesinden önce eklenirse canavar kısa süre kaybolur.
- **Etraf** (`view/weight_view.gd`): savuruşta taş ve toz, vuruş yönünde kamera itmesi (`push`), yürürken basışta küçük sarsıntı. Taşlar `view/rubble.gd` (tek MultiMesh, 150; "Hafif"te yarısı). Kamera yalnızca izlenen oyuncunun vuruşunda oynar.
- **Balta izi** `slash.gdshader` `deep`: baltanın başı nerede ise iz oraya kadar iner; iç yanı saydamdır ki hasar sayıları okunsun. Öfkede iz bakışa değil baltaya bağlıdır.
- **Ses:** `shoot_barbarian` (savuruş), `maul` (isabet), `stomp` (iniş), `tread` (adım).
- **Bakma:** `tools/preview_weight.gd -- <klasör> [leap|wrath] [rank=6] [tough] barbarian` (`tough`: ölmeyen canavarlar, kaldırma böyle görünür).
- **Denge** (botlar, assist 0,35, Zor, 18 tur): yeni Barbar %72; eski Barbar %10, Paladin %75, Savaşçı %25, Keşiş %12 (bunlar 8-10 tur). Can çalmayı yarılamak, hasarı beşte bir kısmak tek başına düşürmedi (%80-90): gücü havadakinin vuramamasından gelir. Düşüren: savuruş arası 1,85 / 1,7 sn, yere inen canavarın hemen saldırabilmesi, E 9 / 8 sn. Yine güçlü bulunursa önce `BarbarianHero.AIR` ve `AIR_SHARE`.
- **Ağır savuruş ve E** (0.22.0, kullanıcı istedi): savuruş iki ayrı harekettir, `FALLS` (sağ omuzdan sola düşer, yere saplanır) ve `TEARS` (yerden sökülür, omza çıkar). Her satır bir an, her sütun bir açı ya da oran; arayı `HeroMotion._key()` yumuşak doldurur. Vuruş anı (`t = 0`) en hızlı an olmalı, `test_motion` bunu denetler. E'den önce `gather_left` boyunca çöker; toz ve taş `WeightView._gather`.

## Büyücü: küçük, ince, süzülen (0.22.0)

Rehberin satırı: süzülür, dik durur, küçük adım atar; uzun toplar, birden bırakır; öldürdüğü ışığa dağılır, meteorun öldürdüğü yanarak savrulur.

- **Gövde:** `heroes.py` `mage()`, kendi iskeleti; şapka boyundan büyük, asa kendinden uzun, kollar geniş yenin içinde. Boyu öteki sınıfların onda dokuzundan kısadır (`test_motion`).
- **Hareket** (`view/mage_motion.gd`): füze atışları sırayla omuz üstünden (`OVER`) ve karşıdan (`ACROSS`). `charge` kristalin doluluğu, `aloft` yerden yüksekliği. Meteorda asayı iki elle kaldırır, `RunSim.METEOR_DELAY` dolunca yere vurur; evrimlide üç kez.
- **Rahip artık ondan türemez:** eski hareketler `view/priest_motion.gd` içine taşındı.
- **Gövdenin baktığı yer** `HeroMotion.looks(p)`: Büyücü otomatik nişanda hedefine bakar, koştuğu yöne değil (`p.auto`).
- **Kristalin ışığı** `view/spell_view.gd` ve `crystal.gdshader`: toplarken ışık içine akar, bırakınca saçılır.
- **Ölenin nasıl gittiği** `Arsenal.ENDS` (`LIGHT`, `BURN`): kurallarda yalnızca bir işarettir, 16. sayının kesrinde taşınır (+0,125 ışık, +0,25 yanık; +0,5 zaten havada ölen). Görüntüsü `horde.gdshader`. Yanık koyu olmalı: közler ilk denemede altın heykel gibi parlıyor ve Büyücü'yü örtüyordu.
- **Meteor** (`sim.impacts`): yer levhaları, taş, kamera; öldürdüklerini `MageHero.CRATER` kadar dışarı savurur. Yaşayanı savurmaz.
- **Ses:** `shoot_mage`, `conjure` (E ve R), `meteor`.
- **Bakma:** `preview_weight.gd -- <klasör> [leap|wrath] [run] [auto] [rank=6] [zoom=0.3] [every=3] [blow=4] mage`; ölümler `preview_deaths.gd -- <resim.png> [light|burn thrown] grunt runner brute`.
