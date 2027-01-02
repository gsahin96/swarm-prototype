# Kod: çalıştırma, mimari, kararlar, co-op, animasyon, dersler, güncelleyici

Eskiden handoff.md'deydi.

## 3. Çalıştırma

Oyuncu sürümü `game/build/SwarmPrototype.exe` (depoda yok, derlenir). Arkadaşlara verilen bağlantı, her zaman son sürüm: <https://github.com/gsahin96/swarm-prototype/releases/latest> (depo herkese açık; yayında üç dosya var: `SwarmPrototype.exe` (173 MB), `version.json`, `pieces.bin`). Hangi sürümün yayında olduğu handoff.md'de. Farklı sürümler aynı odaya giremez; 0.13.0 ve sonrası yenisini kendisi indirir.

Yeni sürüm yayınlamak: `config/version` değerini artır, testleri çalıştır, derle, `tools/make_release.gd` çalıştır, değişikliği GitHub'a gönder, sonra **üç dosyayı birlikte** yayınla (biri eksikse arkadaşların oyunu güncellenmez): `gh release create v<sürüm> game/build/SwarmPrototype.exe game/build/version.json game/build/pieces.bin --title "Swarm Prototype <sürüm>" --notes-file <not dosyası>`. Dosya adı aynı kalsın, yoksa bağlantılar bozulur. Önceki notları örnek al: `gh release view`.

Godot PATH'te değil. `C:\Godot_v4.7.2-stable_win64.exe` bir **klasördür**, içindekiler:

- `Godot_v4.7.2-stable_win64.exe`: editör
- `Godot_v4.7.2-stable_win64_console.exe`: komut satırı ve testler için bu

Derleme, `game/` içinden: `<konsol exe> --headless --path . --export-release Windows build/SwarmPrototype.exe`. Export şablonları kurulu. Yeni bir kopyada önce `--headless --path . --import` çalıştır.

Yararlı seçenekler (`--` sonrasına yazılır): `boss=36` doğrudan boss'a götürür, `hero=archer` (mage, archer, warrior, priest, rogue, barbarian, necromancer, shaman, druid, paladin, monk, bard, bloodlord, exile, rocketeer, warden, chronist, seer; yanlış ad sessizce Büyücü olur) menüyü atlar, `open` bütün kahramanları açar, `gear=axes6,frost3` silahları o kademede verir, `level=2` zorluğu, `map=0..8` haritayı, `hour=0..2` günün vaktini seçer, `light` hafif görüntüyle açar, `quest=0..10` bir görevi hemen başlatır, `tab` Tab panelini açık tutar, `bot` botla oynatır (sessizdir, ses için `sound`), `god` botu ölümsüz yapar, `skip=150` o saniyeye atlar, `shots=<klasör> every=1 quit=8` resim çekip kapanır. `bot` ile `stones=1..3` bütün taşları o kademede verip "Öner"in altısını takar, `progress=<dosya>` başka bir kayıt dosyası kullanır. Ötekiler [game/main.gd](../game/main.gd) başında.

**Pencereyi ekran dışında açmak:** resim çekerken ya da kare süresi ölçerken geçici bir `game/override.cfg` (`[display]`, `window/size/no_focus=true`, `window/size/mode=0`, `window/size/initial_position_type=0`, `window/size/initial_position=Vector2i(-5000, -5000)`) pencereyi odak almadan, ekran dışında açar. Commit'e girmez, derlemeden önce silinir.

## 5. Mimari

Ana fikir: **kurallar görüntüden tamamen ayrı.** `RunSim.tick(commands)` saniyede 60 kez çağrılır; aynı tohum ve aynı tuşlar her zaman aynı sonucu verir. Co-op, ekransız testler ve botlarla denge ölçümü bu sayede mümkün.

| Klasör | İçerik |
|---|---|
| `game/data/` | Denge sayıları ve metinler: düşmanlar, dalgalar, kartlar, sınıf bilgileri, takım zorluğu |
| `game/sim/` | Bütün kurallar. Node, çizim, girdi yok. `run_sim.gd` merkez; `horde.gd` sürü; `gear.gd` ortak silahlar; `bolts.gd` oyuncu mermileri; `enemy_shots.gd` düşman mermileri; `loot.gd`, `quest.gd` (kuleler), `structure.gd` (dev yapılar), `terrain.gd` (engeller), `powers.gd` (geçici güçler), `pets.gd` (golem, peri, iskeletler, totemler), `giants.gd` (seçkin ve şövalye vuruşları), `boss.gd` (dokuz kral, hamleleri `data/kings.gd`); `hero.gd` ve on sekiz `*_hero.gd` |
| `game/net/` | Co-op: `host_session.gd`, `client_session.gd`, `snapshot.gd` (tüm durumu bayta çevirir), `wire.gd` (bayt düzeni), `link.gd` (ENet, oda kodu, UPnP), `beacon.gd` (arkadaşların odalarını bulma) |
| `game/view/` | Çizim: `run_view.gd`, `hero_view.gd`, `*_motion.gd` (animasyon), `character_rig.gd` (iskelet, model adları, canavar hareketlerini pişirme), `monster_motion.gd` (türe özel yürüyüş, vuruş, ölüm), `cape_motion.gd`, `models.gd` (silah ve eşya modelleri), `gear_view.gd`, `loot_view.gd`, `quest_view.gd`, `guide_view.gd` (komutan), `arena.gd` (haritalar, hava), `wildlife.gd` (haritada kımıldayan süsler), `class_view.gd` (ruh ejderi, ışık kalesi, yankı, notalar), `glory.gd` (ayaktaki halka ve kanatlar), `boss_view.gd` (yerdeki bütün uyarılar, kralların dikenleri), `sounds.gd`, efektler, `shaders/` |
| `game/ui/` | `look.gd` (yazı tipi, renk, simge, ortak çizimler), `hud.gd`, `build_panel.gd` (Tab), `tip.gd` (üstüne gelince açıklama), `talk.gd` (konuşmalar), `curtain.gd` (yükleme, zafer, ödül ekranları), `card.gd`, `overlay.gd` (oyun içinde kartlar ve duraklatma), `team.gd`, `progress.gd` (kayıt), `demo.gd` (kahraman sayfasındaki canlı sahne). İki tur arasındaki her şey tek ekranda: `stage.gd` (her karede yeniden çizilen, tıklanan alanları `area()` ile bildiren taban), `room.gd` (lobi, arkadaş listesi, kod), üstüne açılanlar `heroes_page.gd`, `places_page.gd`, `smith_page.gd`, `deeds_page.gd`, sonuçlar `report.gd` |
| `game/tests/` | Testler, bot, denge ölçümü |
| `game/tools/` | `bake_mixamo.gd`, `bake_models.gd` (Blender çıktısını `.res` yapar), `preview_models.gd` (modelleri hareket halinde resimler), `preview_pages.gd` (lobi sayfalarını ve sonuç ekranını resimler), `preview_motion.gd` (bir kahramanın bütün hareketleri), `preview_class.gd` (E ve R, sade ve evrimli), `preview_deaths.gd`, `preview_maps.gd` (tepeden, anıtlar, fırtına), `measure_frames.gd` |
| `tools/models/` | Bütün modellerin kaynağı: `sculpt.py` (araç takımı), `monsters.py`, `heroes.py`, `skins.py` (canavarların öteki haritalardaki kılıkları), `places.py` (haritalar), `sites.py` (anıtlar), `wild.py` (yer süsleri, duvar dışındaki büyük yapılar, kralların çitleri), `things.py` (eşya), `build.py` |
| `art/gemini/` | Gemini'nin ürettiği asıl görseller; `tools/make_grounds.py` bunları döşenebilir zemine çevirir |
| `tools/` | `make_sounds.py`: bütün sesleri ve müziği sıfırdan üretir (numpy ve ffmpeg gerekir) |
| `perf-test/` | İşi bitmiş hız ölçümü. Üstüne bir şey kurulmaz |

**0.21.0'da gelen dosyalar:**

| Dosya | Ne yapar |
|---|---|
| `data/stones.gd` | yirmi taş: sayıları, yazıları, nereden düştüğü, kime yakıştığı (`fit`, `suggest`) |
| `data/traits.gd` | sınıfların artıları, eksileri, yatkın silahları |
| `sim/sockets.gd` | takılı taşların kuralları; E ya da R kullanılınca, vurunca, öldürünce çağrılır |
| `ui/heroes_page.gd` | kahraman sayfası ve taş envanteri |
| `view/stone_view.gd`, `tools/preview_stones.gd` | taşların efektleri ve resimleri |
| `tools/cut_stones.py` | Gemini'nin boyadığı sayfayı yirmi resme keser |

Takılı taşlar ağda `Perks.pack` dizisinin sonunda gider (kademeler ve altı yuva), `Perks` gelen sayıları denetler. Kayıt **ayrı dosyadadır** (`Progress.stones_path()`, `progress_stones.cfg`): 0.20.0 ve öncesi ana kaydı baştan yazarken bilmediği alanları atardı, sürümü geri dönen biri taşlarını yitirirdi. İçinde `stones` (ad → kaç tane), `builds` (kahraman adı → üç dizilim), `booked` (son 12 turun tohumu → ödenen taş ve altın; yarıda bırakıp dönen iki kez ödenmez), `thanked`, `new`. `-- open` ile denenen dizilim ayrı tutulur, kaydedilmez. Bulunan taşlar `main.finds_due` içinde bekler ve bir kez gösterilir.

**0.19.0'da gelen dosyalar:**

| Dosya | Ne yapar |
|---|---|
| `data/kings.gd`, `sim/boss.gd`, `sim/rite.gd`, `sim/hazards.gd` | kralların hamleleri ve şartları; üç fazlı dövüş; on bir şart; halka, ışın, gölet, testere ve kapanan kenar (`sim.hoops`, `beams`, `pools`, `closing`) |
| `sim/terrain.gd` | haritanın dış çizgisi: `edge(nokta)` çizgiye uzaklık (içeride eksi, dışarıda artı), `keep()` içeri çeker, `gates` canavarların doğduğu dış noktalar |
| `sim/blood|exile|rocket|lantern|time|sea_hero.gd` | altı yeni kahraman |
| `view/outline.gd` | aynı çizginin resmi: duvar parçaları, uçurum yüzleri, shader'lara uzaklık resmi |
| `view/scenery.gd` | yeni haritaların duvar dışı ve süsleri |
| `view/hazard_view.gd`, `rite_view.gd`, `craft_view.gd` | kralın tehlikeleri, şartları, altı kahramanın attıkları |
| `tools/preview_throne.gd`, `preview_structures.gd` | kral dövüşünün her hamlesi ve şartı; dev yapılar ve kenardan gelen sürü |
| `tools/models/realms.py`, `realms_land.py`, `kin.py`, `rulers.py`, `newcomers.py` | beş haritanın parçaları, 35 canavar kılığı, beş kral, altı kahraman |
| `tools/fetch_icons.py` | game-icons kopyasından simge alıp bizim biçime çevirir |

Performans için: sıradan düşmanlar node değil, paketlenmiş dizilerdir ve tür başına bir MultiMesh ile çizilir. Sürü 30 Hz düşünür, aradaki kareleri vertex shader doldurur. Boss da aynı dizilerde tek bir kayıttır (`Boss.INDEX`), bu yüzden bütün büyüler ona kendiliğinden işler.

Oyuncunun verdiği her hasar `RunSim.blast()` ya da `RunSim.blow()` üzerinden geçer: kudret, kritik ve kadim güçler orada çarpılır, hangi silahın ne kadar vurduğu `horde.tally`'ye yazılır (tur sonu tablosu ve denge ölçümü oradan okur). Oyunculara vuran her alan saldırısı `add_strike()` ya da `add_line()` ile önce yerde gösterilir.

Yeni ortak silah eklemek: `arsenal.gd`'ye kayıt (fizikselse `STEEL` listesine de), `gear.gd`'de `_use` dalı, `gear_view.gd`'de görünüş, iki simge (`<ad>.svg`, `<ad>_evo.svg`). Hedefle açılacaksa `Perks.LOCKS` ve `Progress.DEEDS`. `test_every_weapon` kademelerin ve evrimin gerçekten güçlendirdiğini denetler.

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
- Okçunun kolları koddan çözülür: sadaktan ok alma, takma, germe, bırakma ([game/view/archer_motion.gd](../game/view/archer_motion.gd)).
- Vuruş anları kurallardan okunur. Kılıcın öne en hızlı geçtiği an hareketten ölçüldü (`slash_a` 0,63 sn, `slash_b` 0,61 sn); [game/tests/test_motion.gd](../game/tests/test_motion.gd) bunu denetler.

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

- **Paketlenmiş float dizisi 32 bittir:** `PackedFloat32Array`'e yazılan 2,8 geri okununca 2,8'den küçüktür; `>= NEED` hiç doğru olmaz. Deniz Feneri ve Çan bu yüzden hiç çalışmıyordu, hata da vermiyordu. Karşılaştırırken küçük bir pay bırak.
- **Ölenin boşalan yeri eski numarasını taşır:** `uid` ile hedef tutan şey (evcil yaratık, takip eden mermi) hayalete saldırabilir; `_remove_dead` artık numarayı da siler.
- **Sessizlik başarı değildir (0.21.0):** `test_sim.sh` bilgisayar meşgulken bir parçayı 100 saniyede kesiyordu, çıktıda yalnızca "0 failed" satırları kaldığı için düşen bir denetim bir süre görülmedi. Artık sonuçsuz biten parça `FAIL ... ended without a result` yazar (`test_layout.sh` de), `tools/measure.py` de çıkış kodunu yazar. Çıktıyı süzerken parça sayısını da say. `test_input.gd` sonucu "0 failed" diye yazar, ötekiler gibi "checks" demez.
- **Testte denge sayısını elle yazma:** taşın payı değişince altı denetim düştü. `Stones.number()` ya da `Stones.DATA`'dan oku.
- **Uzun ölçümü kodun kopyasında yap** (`GAME=<kopya>/game python tools/measure.py ...`; kopyada önce bir kez `--import`): ölçüm sürerken `sim/` ya da `data/` değişirse turların yarısı başka kuralla oynar.
- **Çarpanlar üst üste binince ikisi birden denenir:** aynı yeteneği güçlendiren üç taş çarpılınca aşırı, toplanınca makuldü. Yeni bir "daha sert" etkisi eklerken en kötü birleşimi ölç.
- **Kusursuz bot kralı ölçemez:** bot uyarıyı ilk karede görüyordu ve 200 saniyelik kral dövüşünde hiç vurulmuyordu. `bot.lag` (saniye) uyarıyı ve şartı geç fark ettirir; kral ölçerken 0,45-0,7 ver.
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
