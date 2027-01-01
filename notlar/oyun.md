# Oyunun içeriği: sınıflar, güçlenme, haritalar, akış

Eskiden handoff.md'deydi. Sayıların aslı `game/data/` içinde; burası özeti.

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

### Güçlenme ([game/data/arsenal.gd](../game/data/arsenal.gd), kart seçimi [game/data/upgrades.gd](../game/data/upgrades.gd))

- **5 silah yuvası** (ilki sınıfın kendi silahı) ve **6 pasif yuvası** (son ikisi kilitli başlar). Herkese açık 21 silah, 12 pasif. 10 silah baştan açık, 11 silah ve Bilgelik pasifi hedeflerle açılır.
- Silah, E ve R 5 kademedir. **Evrim** altıncı adımdır: silah için eşi olan pasif de gerekir (kartta ve Tab'da yazar), E ve R için gerekmez. **Evrim yalnızca sandıktan çıkar**; hazır olan varsa ekranda "EVRİM HAZIR" yazar.
- **Sandık** (seçkin, Kara Şövalye, sınama ödülü) tek kart gösterir ve yerde bekler.
- Yeni silahların toplam çıkma şansı, kaç silah açık olursa olsun aynıdır (`Upgrades.weight`). Yoksa havuz büyüdükçe bütün kurulumlar zayıflıyor; ölçüldü.
- **Kadim güçler** (36 tane, çoğu bedelli): Bilge'nin görev ödülü. Ritimle değişenler `sim/powers.gd` içinde.
- Öğrenecek bir şey kalmayınca Şifa ya da +25 altın.

### Harita ve akış

- Türler: iskelet, goblin, kırmızı dev, **barutçu** (yaklaşınca ya da ölünce patlayan fıçı bırakır, sürüyü de yaralar), **kara büyücü** (8,5 m'den atar), seçkin, **Kara Şövalye** (5:30, ara boss), boss. Sayılar [game/data/enemy_types.gd](../game/data/enemy_types.gd).
- **Dört harita** ([game/data/maps.gd](../game/data/maps.gd)), her biri öncekinin kralı devrilince açılır:

| Harita | Dev yapı | Kral (10:00) |
|---|---|---|
| Kadim Avlu | Ulu Çeşme: halkasında 3 sn dur, herkes %50 iyileşir | Kemik Kral: yer sarsma, dikenler, kıymıklar |
| Kızıl Çöl | Mancınık: barut fıçısını taşı, 30 sn taş yağar | Kum Devi: yere gömülür, altından çıkar |
| Buz Mahzeni | İki Buz Rünü: sürüyü dondurur | Karakış Lichi: ışınlanır, çapraz buz hatları |
| Kül Kalesi | Yok, onun yerine ikinci evrede lav yükselir | Ejder Lordu: alev soluğu, meteorlar, hücum; iki evreli |

- Sıradan düşman ve devlerin canı haritaya göre 1 / 1,07 / 1,14 / 1,22 kat (`Maps.TOUGH`).
- Krallar: 200.000 can (haritaya göre 1 / 1,08 / 1,15 / 1,3 kat). 140 sn'de çıldırır, **75 sn sonra kıyamet** herkesi öldürür. Arada **kadim mühür** yanar: mavi çemberde 3 sn durmak %5 hasar verir ve 4 sn sersemletir.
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
- **Hedefler** (`Progress.DEEDS`): 30 tane; altın verir, 14'ü silah, pasif ya da yuva, 10'u kahraman açar. Kayıt `user://progress.cfg` (Windows'ta `%APPDATA%\Godot\app_userdata\Swarm Prototype`), exe'den ayrı durur: yeni sürüm aynı kaydı bulur, kimse yeniden kasmaz. **Bu klasörün adı `config/name`'den gelir:** oyunun adı değişirse eski kayıt taşınmalı. Botlar kayda dokunmaz ve her şeyi açık oynar, testler ayrı dosya kullanır.
