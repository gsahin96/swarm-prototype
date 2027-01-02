# Oyunun içeriği: sınıflar, güçlenme, haritalar, akış

Eskiden handoff.md'deydi. Sayıların aslı `game/data/` içinde; burası özeti.

## 4. Oyunun içeriği

**Tuşlar:** WASD hareket, fare nişan, E yetenek, R ulti (6. seviyede açılır), C otomatik nişan, 1-2-3 kart seçimi, 4 zar (kartları yeniden çeker), Tab evrim tablosu ve sayılar (üstüne gelince açıklama), tekerlek yakınlaştırma, Esc duraklatma (co-op'ta oyun durmaz).

### Sınıflar

| | Silah | Pasif | E | R |
|---|---|---|---|---|
| Büyücü (100 can) | Arkan Füzeler | Büyü Akışı: E veya R sonrası 3 sn %50 hızlı füze | Meteor: öldürdüğünü yanarak savurur | Buz Çağı |
| Okçu (90) | Delici Oklar | Avcı Adımı: 12 m koşunca dev ok | Sıçrayan Atış | Ok Yağmuru |
| Savaşçı (120) | Geniş Kılıç, seçkin ve boss'a 1,8 kat | Savaş Öfkesi: 90 vuruşta 5 sn tam daire savurma, can | Kalkan Hücumu: koşar, devirir, canı ve zırhı kadar kalkan (4 sn) | Meydan Okuma: çeker, darbelerin %60'ını keser, 12 m yakındaymış gibi canavarları üstüne alır |
| Rahip (100) | Kutsal Küreler, düşmandan düşmana sıçrar | İnanç: 45 vuruşta kendine ve 8 m içindeki dostlara %7 can, çevreye hasar | Kutsal Alan: çevresinde açılır, onunla yürür, iyileştirir ve yakar | Mucize: %40 can, düşenleri kaldırır, 2,5 sn korur |
| Suikastçı (95) | İkiz Hançerler, kısa menzil | Kan Dansı: art arda öldürme hız verir (30'a kadar), darbe yarısını götürür | Gölge Adımı: 8 m ışınlanma, iki uçta hasar | Hançer Dansı: 2,4 sn dokunulmaz |
| Barbar (110) | Dev Balta: yavaş, çok geniş; her vuruş havaya kaldırır, ilki geri fırlatır, her isabet can verir | Kan Öfkesi: canı azaldıkça %60'a kadar hızlı vurur | Yer Yaran: 0,4 sn çöküp güç toplar (o sırada yarım hasar alır), fareye sıçrar, indiği yerde herkesi zıplatır, çevresi sendeler | Ölümsüz Öfke: 4 sn ölemez, baltasıyla döner |
| Nekromant (95) | Ruh Oku, hedefini kendi arar | Ölüleri Çağır: 16 öldürmede bir iskelet kalkar (en çok 4), vurduğu düşman yerinde kalır | Kemik Mızrağı: herkesi deler | Ölüler Ordusu: 6 iskelet, 12 sn |
| Şaman (100) | Zincir Şimşek, 2 düşmana atlar | Ataların Öfkesi: 45 çarpmada şaman ve totemleri yeri sarsar | Ata Totemi: 10 sn çevresini döver | Fırtına Ruhu: 5 sn çevreye yıldırım |
| Druid (105) | Diken Kökü, önünde yerden çıkar | Şifa Çiçekleri: 22 öldürmede bir çiçek, basan %8 iyileşir | Sarmaşık: 3 sn yere bağlar | Ayı Biçimi: 8 sn, kalın post, pençe |
| Paladin (110) | Işık Gürzü, önünde yeri döver | Kutsal Yemin: her zırh puanı hasarı %4 artırır; 60 isabette (bir vuruştan en çok 5 sayılır) kendine ve 9 m içindeki dostlara %12 kalkan | Dönen Kalkan: düşmandan düşmana seker, koluna döner, her isabeti kalkan verir | Işık Kalesi: içindekiler yarım hasar alır, mermiler kenarında söner |
| Keşiş (105) | Demir Yumruk, her dördüncüsü tam daire tekme | İç Güç: her uçan tekmeden sonra 2,2 sn %32 hızlı, %20 sert | Uçan Tekme: içlerinden uçar, 2-3 hakkı birikir | Ruh Ejderi: çevresinde dönen ejder değdiğini yakar |
| Ozan (95) | Neşeli Notalar, herkesi delip geçer | Nakarat: her dördüncü ezgi patlar, 10 m içindekilere %15 saldırı hızı, %8 koşma hızı | Yankı: ses halkası gider, geri dönerken bir daha vurur | Büyük Final: çevredekiler dans eder, dostlar her vuruşta %2 iyileşir |
| **Kan Lordu** (96) | Kan Çekişi: kan çeker, sıçrar, verdiği hasarın bir payı can olur | Kızıl Susuzluk: çaldığı can doldukça sonraki emişi güçlenir; dolu canda çalınan kalkana döner | Kan Gölü: yere karışır, dokunulmaz, altından geçtiklerinin canını çalar | Kan Vebası: farenin olduğu yere bulaşır, patlar, canı ona getirir |
| **Sürgün** (112) | Rünlü dev kılıç | Rün Gücü: her atılış sonraki vuruşları güçlendirir, ışık savurur | Kırık Kanatlar: üç kez atılır, üçüncüsü serer ve kalkan verir | Yeminin Dönüşü: kılıç bütünlenir, sonunda rüzgâr olup biçer |
| **Fişekçi** (92) | Çok hızlı tabanca, arada kurbağa roketi | Coşku: kısa sürede çok öldürünce hızlı ateş eder ve koşar | Kapan Kurbağalar: basanı ısırır, tutar, patlar | Koca Kurbağa: fareye dev roket |
| **Fener Bekçisi** (122) | Zincirli geniş orak | Ruh Feneri: öldürdükçe kalıcı zırh ve hasar | Ruh Kancası: çizgidekileri ayağına çeker | Beş Duvar: ışık duvarları, geçen yaralanır, dostlar kalkan alır |
| **Zaman Ustası** (95) | Sürünün ortasına saatli bomba | Biriken Zaman: dolunca yakındaki herkesin E ve R'si erken gelir | Zaman Yarığı: düşman ağırlaşır, dost hızlanır | Geri Sar: 4 sn öncesine döner, kaybedilen can geri gelir, dostlarınki de |
| **Deniz Kâhini** (115) | Düşmanın üstüne inen dokunaç | Derinlerin Çocukları: vurdukça yanında dokunaç büyür | Derinin Çağrısı: fareye dokunaç diker, hepsi birden vurur | Kraken Uyanıyor: kendi başına vuran dokunaçlar |

Kalın yazılanlar 0.19.0'da geldi. Fikirleri kullanıcının verdiği karakter videosundan (sırayla Vladimir, Riven, Jinx, Thresh, Zilean, Illaoi); ad, görünüş ve metin bizim. Kod: `sim/blood|exile|rocket|lantern|time|sea_hero.gd`.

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
| Kan Lordu, Sürgün, Fişekçi | baştan açık (kullanıcı "mutlaka olsun" dedi) |
| Fener Bekçisi | kralın bir şartını yerine getir (`rite1`) |
| Zaman Ustası | beş yeni haritadan birinde 8 dakika dayan (`far8`) |
| Deniz Kâhini | bir turda 300 can çal (`stolen`) |

Toplanan sayılar (`Progress.TOTALS`) turdan tura birikir, kaybedilen turlar da sayılır. Odaya katılan arkadaş kendi açtığı kahramanları seçebilir.

Hareket hızı hepsinde 5,6 m/sn. Seviye için gereken XP: `5 + 4l + 0,6l²`.

### İki hasar türü, artılar ve eksiler (0.21.0)

Kullanıcı istedi: "yetenek hasarı ve fiziksel hasar iki ayrı kategori olsun, karakterlere ona göre kasılsın."

- Her silahın, E'nin ve R'nin türü sabittir (`Arsenal.type()`, yazısı `TYPES`, rengi `Look.HARM`: fiziksel turuncu, yetenek mavi). Fiziksel kahramanlar: Okçu, Savaşçı, Suikastçı, Barbar, Paladin, Keşiş, Sürgün, Fişekçi, Fener Bekçisi. Yetenek: Büyücü, Rahip, Nekromant, Şaman, Druid, Ozan, Kan Lordu, Zaman Ustası, Deniz Kâhini.
- `Kudret` pasifi yalnızca fiziksel, yeni **Büyü Gücü** (`sorcery`) yalnızca yetenek hasarını artırır. Demirci'nin kudreti, kadim güçler ve Fener Bekçisi'nin ruhları ikisine de işler (`p.might`). Türün çarpanını (`p.physical`, `p.sorcery`, yatkın silah, Kaplangözü, Ametist) `Sockets.forge` `horde.force` tablosuna yazar, `Horde.damage` uygular.
- Kartlar kahramanın türüne ve yatkın olduğu iki silaha daha sık çıkar; yatkın silah %20 sert vurur (`Traits.FOND`). Her sınıfın üç **yatkın pasifi** de var (`Traits` `calm`, `Upgrades.CALM`): daha sık çıkar, güçleri aynıdır.
- Kudret ve Büyü Gücü yalnızca kahramanda o türden vuran bir şey varsa önerilir (`Upgrades.useful`). Zarla geri yollanan üç kart hemen geri gelmez.
- Her sınıfın artısı ve eksisi `data/traits.gd` içinde. Seçim ekranındaki satırlar elle yazılmaz, gerçek sayılardan hesaplanır (`Traits.lines`). Koşma hızına dokunulmadı.

### Taşlar (0.21.0, [game/data/stones.gd](../game/data/stones.gd), [game/sim/sockets.gd](../game/sim/sockets.gd))

- **Nereden gelir:** Kara Şövalye 1, kralın her faz geçişi 1, kralın ölümü 1/2/3 (Macera, Zor, Kâbus), öteki devler %14-24 ihtimalle (sınamadaki Cellat taş bırakmaz). Düşen taş yerden toplanmaz, **herkese kendi taşı** verilir; az olan ve hiç olmayan daha sık gelir (`Stones.draw`). Turu kaybeden ya da yarıda bırakan da bulduğunu alır.
- **Başlangıç:** herkes Yakut, Çakmaktaşı ve Zümrüt ile başlar. Eski kayıtlar, kazanılmış haritalara göre birkaç taş daha alır (`Progress._thank`, bir kez).
- **Kademe:** aynı taştan 1, 3, 6 tane olunca I, II, III. kademe (x1, x1,35, x1,7). Fazlası 60 altındır.
- **Takma:** E'ye 3, R'ye 3; kahraman başına üç dizilim. Aynı taş bir kahramanda bir kez. R'deki etki E'dekinden güçlüdür; sık kullanılan E her seferinde daha az verir (`Stones.beat`).

| Hasar | Dolum | Koruma | Denetim |
|---|---|---|---|
| Yakut (alev), Çakmaktaşı (kıymık), Kaplangözü (fiziksel), Ametist (yetenek), Obsidyen (yarı candan azına), Lal (devlere), Aytaşı (yavaşlamışa), Gül Kuvarsı (kritik), Oniks (can karşılığı) | Safir (dolma), Kehribar (öldürdükçe), Lacivert Taşı (E ve R birbirini doldurur) | Zümrüt (can), İnci (kalkan), Kantaşı (can çalma), Yeşim (zırh ve koşma), Mercan (azami can) | Akuamarin (yavaşlatma), Opal (girdap), Yıldıztaşı (alan ve süre) |

- **Kartlara etkisi:** her taş bir silahı dört, bir pasifi iki buçuk kat sık getirir (`Stones.CALLS`, `CALL`, `CALL_PASSIVE`; "Sık gelen kartlar" diye yazar). İki başka dizilimle aynı sınıf artık neredeyse iki ayrı sınıf kadar farklı silah alır; ölçümü denge.md'de.
- **Dokunulmaz yapan yetenekler** (`Stones.SHELTERS`: Kan Lordu E, Barbar, Suikastçı ve Rahip R): Safir, Kehribar ve Lacivert onlarda %40'ı kadar işler, Yıldıztaşı süreyi uzatmaz. Yoksa kahraman ölmez oluyordu (ölçüldü: %90-100 dokunulmaz).
- **İnci** öteki kalkanların üstünde durur (`PlayerState.bare()` onsuz kalkandır): önce o harcanır, kendi süresinde söner (`pearl_until`), üst üste birikmez. Kalkan veren yeni bir yetenek `p.shield` değil `p.bare()` üzerinden hesaplar. Kalkanı birkaç dost verdiyse her birine kendi payı yazılır.
- **Ne kazandırdığı** Tab'da, sonuç ekranında ve geçmişte, imleç taşın üstündeyken yazar: `Sockets.gave`, ölçüsü `Stones.MEASURE`. Hasarı çarpan taşta bu, o taş olmasaydı eksik kalacak hasardır (`Horde._thank`).
- Gri noktalı taş o yetenekte az işe yarar, nedeni altında yazar (`Stones.why_not`).
- **"Öner"** (`Stones.suggest`): önce yeteneğe uyanlar (`fit`; hasarının çoğunu E ya da R'den alan sınıflara keskinleştiren taşlar, `BITES`), sonra kademesi yüksek olan ve sınıfın yatkın silahını ya da pasifini çağıran (`_kin`); aynı yeteneğe aynı türden üç taş koymaz.
- **Sesler:** `stone` (düşen taş), `socket`, `unsocket` (takma, çıkarma), `shimmer` (R'deki taşlar R'yle birlikte çınlar). `tools/make_sounds.py` içinde `@apart` ile: kendi zarları var, eski sesler yeniden üretilince değişmez.

Taşın ne yaptığı yazısı `Stones.says(taş, E/R, kademe, kahraman)`: sayılar o kahramana göredir. Yeni taş `KEYS`'in **sonuna** eklenir; resmi `assets/art/stones/<id>.webp`.

### Güçlenme ([game/data/arsenal.gd](../game/data/arsenal.gd), kart seçimi [game/data/upgrades.gd](../game/data/upgrades.gd))

- **5 silah yuvası** (ilki sınıfın kendi silahı) ve **6 pasif yuvası** (son ikisi kilitli başlar). Herkese açık 23 silah, 14 pasif. 12 silah baştan açık, 11 silah ve Bilgelik pasifi hedeflerle açılır (`Perks.LOCKS`).
- Silah, E ve R 5 kademedir. **Evrim** altıncı adımdır: silah için eşi olan pasif de gerekir (kartta ve Tab'da yazar), E ve R için gerekmez. **Evrim yalnızca sandıktan çıkar**; hazır olan varsa ekranda "EVRİM HAZIR" yazar.
- **Sandık** (seçkin, Kara Şövalye, sınama ödülü) tek kart gösterir ve yerde bekler.
- Yeni silahların toplam çıkma şansı, kaç silah açık olursa olsun aynıdır (`Upgrades.weight`). Yoksa havuz büyüdükçe bütün kurulumlar zayıflıyor; ölçüldü.
- **Bekleme süresi (0.20.0):** savaşta silahın ortasında kalan saniye, köşesinde kademesi yazar; 2 saniyeden sık vuranlarda yalnızca kademe (`Look.SLOW`). Buz Zırhı hazırken sayı göstermez, kırılınca gösterir.
- **Geri itme (0.20.0):** Kıyamet Çanı çalınca çevresinden bir dalga yayılır (38 m/sn, 23 m; `sim/peal.gd`), değdiği yaratığa hasar verir ve onu havaya savurur (`Horde.hurl`): dipte 9,5 m, dalganın ucunda 5 m. Uçan, yatan ve kalkan yaratık (toplam 1,9 sn) vurmaz ve başka hiçbir şeyle itilmez. Herkes ömründe **bir kez** savrulur, ikinci çan yalnızca hasar verir. Kim ne kadar uçar: `EnemyTypes.THROW` (krallar ve Kara Şövalye / Cellat 0, seçkin 0,35, iri 0,6). Haritanın kenarından dışarı ve kayaların içine düşen olmaz. Öteki silahların küçük itmeleri (`PUSH`) ayrıdır ve değişmedi. Başka bir yeteneğe vermek için: `damage_wave()` ya da tek tek `hurl(i, nereden, kaç metre)`.
- **Can çalma (0.19.0):** pasif `drain` (bütün hasarın küçük bir payı can olur), silahlar `bats` ve `chalice`, güçler `thirst`, `brim`, `glutton`. Hepsi `p.steal()` ve `RunSim._drink` üzerinden geçer; kaynağı savunma dökümünde görünür.
- **Kadim güçler** (39 tane, çoğu bedelli): Bilge'nin görev ödülü. Ritimle değişenler `sim/powers.gd` içinde.
- Öğrenecek bir şey kalmayınca Şifa ya da +25 altın.

### Harita ve akış

- Türler: iskelet, goblin, kırmızı dev, **barutçu** (yaklaşınca ya da ölünce patlayan fıçı bırakır, sürüyü de yaralar), **kara büyücü** (8,5 m'den atar), seçkin, **Kara Şövalye** (5:30, ara boss), boss. Sayılar [game/data/enemy_types.gd](../game/data/enemy_types.gd).
- **Dokuz harita** ([game/data/maps.gd](../game/data/maps.gd)). İlk dördü sırayla açılır, beş yenisi herkese açık (`Maps.open`). Hiçbiri kare değil: dış çizgisi `Maps.SHAPES` (üst üste binen daire, kutu ve çokgenler). **0.20.0'dan beri hepsi tek açık alan** (kullanıcı istedi): içinde delik, köprü, koridor ya da ayrı ada yok; 24 m genişliğinde bir top her yere yuvarlanabilir (`test_outlines`). Canavarlar yalnızca dış çizginin dışında doğar (`Terrain.gates`), koşarak gelir; duvardan atlar ya da dış kenardan tırmanır, oyuncu çizgiden çıkamaz.

| Harita | Şekli | Dev yapı | Kral |
|---|---|---|---|
| Kadim Avlu | dört yapraklı yonca | Ulu Çeşme: 3 sn dur, herkes %50 iyileşir | Kemik Kral |
| Kızıl Çöl | kenarı eğri büğrü tek kum çanağı | Mancınık: fıçıyı taşı, taş yağar | Kum Devi |
| Buz Mahzeni | altıgen | iki Buz Rünü: sürüyü dondurur | Karakış Lichi |
| Kül Kalesi | sekiz köşeli kale | yok | Ejder Lordu |
| Gök Adası (0.19.0'da Gök Adaları) | bulutların üstünde beş yapraklı tek büyük ada | Rüzgâr Kapısı: üstünde durursan seni öbür uca fırlatır, koşanı atmaz | Fırtına Ankası |
| Batık Liman | kuzeyi yuvarlak, güneyi düz rıhtım | Deniz Feneri: dönen ışık yakar | Derinlik Anası |
| Mantar Ormanı | eğri kenarlı tek geniş açıklık | Peri Halkası: sürü dans eder | Köklerin Kraliçesi |
| Çark Kalesi | on dişli çark, ortasında saat kadranı | Kurma Kolu: yelkovan döner, biçer | Çarkların Efendisi |
| Kızıl Katedral | geniş, kısa kollu haç | Büyük Çan: sersemletir | Kan Kontesi |

- Sıradan düşman ve devlerin canı haritaya göre değişir (`Maps.TOUGH`).
- **Son bölüm (0.19.0):** 10:00'da sürü biter, perde iner, takım kralın kendi meydanına geçer (`RunSim._cross`, `Maps.THRONES`). Orada yaratık doğmaz; herkes kalkar, silahlar krala döner.
- **Krallar** ([game/data/kings.gd](../game/data/kings.gd), [game/sim/boss.gd](../game/sim/boss.gd)): üçer faz, 22 hamle arasından her fazda başka bir küme. Can 320.000 (krala göre 1-1,15 kat, kişiye göre `Party.KING_HEALTH`). 240 sn'de çıldırır, 75 sn sonra kıyamet. Arada **kadim mühür**: mavi çemberde 3 sn durmak %5 hasar ve 4 sn sersemletme.
- **Şartlar** ([game/sim/rite.gd](../game/sim/rite.gd)): faz geçişinde ve her 27 saniyede bir kral bir şey ister. Yapılırsa kral sersemler, takım biraz iyileşir; yapılmazsa canın büyük payı gider. Mühür Kareleri (herkese bir kare), Kendi Rengin, Yükü Paylaşın, Dağılın, Sipere Gir, Ruhları Yakala, Fırtınanın Gözü, Sırayla Bas, Kalkanı Kır, Kıpırdama, Zinciri Kopar. Kaç kişi olursa olsun yapılabilir; düşen oyuncu sayılmaz. Paylar (ajanların denemesinden sonra, 0.19.0): göz açılınca 0,35 sn, Dağılın'da çember bitişe 1,65 sn kala durur, üç ve daha çok kişide Kıpırdama bir kişinin hatasını bağışlar, Yükü Paylaşın'da gelmeyen de öder, Fırtınanın Gözü'nde dışarıda 1,4 sn hakkın var, 7 m'den uzak duranlar birbirine değil kendi direğine zincirlenir. Her kralın dövüş içinde iki ayrı şartı var; iki şart arasında en az 2,5 sn. Tutmayınca kimin yüzünden olduğu yazar (`Rite.blame`).
- Engeller: haritaların anıtları (`Maps.SITES`) ve rastgele kayalar ([game/sim/terrain.gd](../game/sim/terrain.gd)); ızgaranın her karesi kendine en yakın engeli bilir. Kimse içinden geçemez, düşman kenarından kayar, mermiler üstünden uçar.
- **On dalga**, her biri bir dakika: 51 sn dövüş, 9 sn nefes. Nefeste yenisi doğmaz, kalanlar dövüşmeye devam eder.
- Zaman çizelgesi [game/data/waves.gd](../game/data/waves.gd): 10 kule (`TOWERS`), seçkinler 1:30'dan sonra her dakika, Kara Şövalye 5:30, çember ve goblin akınları.
- **Kuleler** ([game/sim/quest.gd](../game/sim/quest.gd)), çemberinde 1,8 sn durunca başlar:
  - mavi, Komutan: 15 sn'lik destek (9 çeşit, [game/data/boons.gd](../game/data/boons.gd))
  - sarı, Bilge: görev (sancak, işaret ateşleri, gülle yuvarlama, erzak, periler); ödül kadim güç
  - mor (0.18.0'a kadar kızıl), Lanet: sınama (öldürme, kuşatma, zincirli çember, ölüm dalgası, karanlık, cellat); ödül ruh küresi, iki sandık, altın
- **Arkadaşın efektlerini kapatma (0.18.0):** Tab basılıyken arkadaşın kutusundaki düğmeye tık ya da sayı tuşu (1-4). Yalnızca o ekranı değiştirir, sesler kalır. Kahraman, ad, can barı, Rahip'in iyileştirme alanı ve Paladin'in kalesi hep görünür; düşen oyuncu o arkadaşı izlerken efektleri de görür. Seçim aynı ad ve aynı kahraman için program kapanana kadar sürer.
- Yerde: kırılan sandıklar (üstüne yürü), yeşil iksir (yarısı yakındaki dostlara), mıknatıs, ejder ateşi, altın. Dört **can çeşmesi**, haritada yeşil artı.
- **Zorluk** ([game/data/difficulty.gd](../game/data/difficulty.gd)): Macera, Zor, Kâbus. Sonraki, zaferle açılır.
- **Demirci** ([game/data/perks.gd](../game/data/perks.gd)): 16 kalıcı güçlendirme, sonuncusu (Ruh Gücü) sonsuz. İade edilebilir.
- **Hedefler** (`Progress.DEEDS`): 35 tane; altın verir, 14'ü silah, pasif ya da yuva, 13'ü kahraman açar. Kayıt `user://progress.cfg` (Windows'ta `%APPDATA%\Godot\app_userdata\Swarm Prototype`), exe'den ayrı durur: yeni sürüm aynı kaydı bulur, kimse yeniden kasmaz. **Bu klasörün adı `config/name`'den gelir:** oyunun adı değişirse eski kayıt taşınmalı. Botlar kayda dokunmaz ve her şeyi açık oynar, testler ayrı dosya kullanır.
