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

**Yayında olan: 0.20.0** (2 Ocak 2027; "Bunları da düzelt sonra yayınla"). Yayındaki 0.19.0 kendini gerçek GitHub'dan 18 saniyede buna güncelledi (7 MB). 0.19.0 ile aynı odaya giremez. Kullanıcıdan henüz izlenim yok. 0.19.0'ın özeti (gece çalışması: dış çizgili haritalar, kral bölümü, can çalma, altı kahraman) notlar/gecmis.md'nin başında.

1. **Haritalar tek parça.** İstek: "Haritalar tek parça olsun, koridor falan olmasın. Yaratıklar haritanın ortasındaki uçurumdan çıkıyor, onu kaldır. Haritanın sınırları dışından gelsinler." Eskiden Avlu dışında her haritada 2-6 delik vardı ve 3 m'den genişlerinden yaratık çıkıyordu.
   - Yeni `Maps.SHAPES` (dokuzu da tek açık alan), delik desteği kalktı (`Maps.HOLE`, `Outline.holes`, shader'lardaki delik kanalı). Çark Kalesi'nin ortasına kadran (`Arena._dial`); gül avlusu ve bir can çeşmesi içeri alındı; "Gök Adaları" artık "Gök Adası"; goblin akını da kenarın dışında başlar (`Terrain.beyond`). 4-8'in seçim resmi Gemini'de yeniden yapıldı (`art/gemini/map_*_open.png`).
   - Sınaması `one_open_ground`: 24 m'lik top (kral meydanlarında 16 m) her yere yuvarlanmalı. Eski Adalar'ı yakaladı.
   - Zorluk aynı: 96 turda eskiyle 58, yeniyle 60 zafer.
2. **Geri itme.** Kıyamet Çanı sürüyü savurur; her düşman ömründe bir kez, boss'lar hiç. Ayrı dalda denendi: "beğendim ana oyuna ekle". Nasıl çalıştığı notlar/oyun.md, görüntüsü notlar/gorsel.md, ölçümü notlar/denge.md. Videoları: <https://www.youtube.com/watch?v=d8KC9ET57KE>, <https://www.youtube.com/watch?v=T6SSiotMF6c>.
3. **Bekleme süresi resmin üstünde** (`Look.weapon`, `Look.pause_left`): silahlar, E, R, Tab'da arkadaşların E ve R'si. 2 saniyeden sık vuran silahta sayı yok (`Look.SLOW`). Bu arada düzelen eski hatalar: Zaman Kırığı gücüyle yazan süre %35 uzundu (`PlayerState.recovery()`); Tab'daki Evrimler listesinin son satırı örtülüyordu.

**Denendi:** bütün testler; dört gerçek oda (Gök Adası 3 kişi iki kez, biri 6:06'ya, iki sınamayı da geçerek; Çark Kalesi 4 kişi 4:59; Katedral 2 kişi, 3:08'de yenildi) ve Çark Kalesi'nin kral dövüşü (3 kişi), hepsinde `repairs 0`, `somebody idle 0`; haritaların ve kenardan gelen sürünün resimleri; 0.19.0'dan kendini güncelleme. **Denenmedi:** gerçek oyuncularla; yeni haritalarda 5 kişi; yeni haritalarda kare süresi tek başına; savurmanın sesi kulakla (var olan `quake` ve `thud`).

**Kullanıcıya sorulacak:** kral zor mu kolay mı (botlarla Macera'da kolay, Kâbus'ta neredeyse geçilmez), şartlar ilk görüşte anlaşıldı mı, haritalar artık istediği gibi mi.

**Sırada olabilir (kullanıcı istemedi):** savurmayı başka yeteneklere vermek; sık vuran birine verilirse denge yeniden ölçülmeli.

### Süren iş

**0.21.0: taşlar, hasar türleri, sınıf özellikleri** (2 Ocak 2027; dal `tas-sistemi`, kopya `.claude/worktrees/tas-sistemi`).

**İstek:** "Savaşçı'yı da Büyücü'yü de aldığımda hemen hemen aynı skilleri alıp aynı pasiflerle birleştiriyoruz, sıkıcı." Boss'lardan düşen taşlar genel envantere gelir; turdan önce kahramanın E ve R'sine üçer taş takılır; 20 farklı taş. Seçim ekranı videodaki gibi (<https://www.youtube.com/watch?v=InrwbwqMMz4>, <https://shapeofdreams.web.app/>): kahramanın ayrıntıları, sınıfına göre artı ve eksileri görünür. Yetenek hasarı ve fiziksel hasar iki ayrı tür. Her şeye onay var, soru sorma. En sonda ajanlarla 1, 2, 3, 4, 5 kişi oyna, dene ve **yayınla**.

**Karar:**
- Her silahın, E'nin, R'nin türü sabit (`Arsenal.type()`). Fiziksel kahraman: Okçu, Savaşçı, Suikastçı, Barbar, Paladin, Keşiş, Sürgün, Fişekçi, Fener Bekçisi; kalan dokuzu yetenek. `Kudret` yalnızca fiziksel, yeni pasif `Büyü Gücü` (`sorcery`) yalnızca yetenek hasarı. Demirci, kadim güçler, komutan ikisine de işler. Kartlar kahramanın türüne ve sevdiği iki silaha yaslanır.
- Artı ve eksiler `data/traits.gd`; koşma hızına dokunulmaz (kullanıcı onayladı).
- Taşlar `data/stones.gd` + `sim/sockets.gd`: 20 taş, üç kademe (1, 3, 6 kopya), R'de E'dekinden güçlü. Kara Şövalye 1, kral 2-4 taş; herkese kendi taşı. Ağda `Perks.pack` dizisinin sonuna eklenir.
- Kayıt: taş sayıları ve kahraman başına üç dizilim, adla.

**Bitti:**
1. Kurallar (`54722e9`): `data/stones.gd`, `data/traits.gd`, `sim/sockets.gd`, kayıt, botlar, yeni kural testleri.
2. Kahraman sayfası baştan yazıldı (`ui/heroes_page.gd`): üstte 18 yüz, solda sayılar, artılar, eksiler, yatkın silahlar ve canlı sahne; sağda iki sekme: Yetenekler ve Taş envanteri (E ve R'ye üçer yuva, üç dizilim, "Öner", "Boşalt", 5x4 taş, altta taşın bu kahramanda tam ne yaptığı). Seçim anında geçerlidir, sayfa kapanmaz; kilitliye bakılabilir. Lobide "Taş envanteri" düğmesi ve adımın altında takılı taşlar. `test_input` ve `test_layout` (artık altı parça: `sh tests/test_layout.sh`, 50 sn) geçti.
3. Yirmi taşın resmi Gemini'den (`art/gemini/stones.jpeg`, `python tools/cut_stones.py` keser).
4. Savaş ekranı ve efektler (`634a4b6`): E ve R'nin altında takılı taşlar, düşen taş kartı, Tab, kartta hasar türü ve "Yatkın", "Bulduğun taşlar" ekranı (`curtain.show_finds`), sonuç ekranı, geçmiş; `view/stone_view.gd`, dört yeni ses. Resimlerine bakıldı.
5. Bütün testler geçti (kurallar, hareket, shader, ağ, sayfalar, tuşlar, güncelleyici); taşlarla üç kişilik iki gerçek oda `repairs 0`, `somebody idle 0`.
6. Denge, eski taş sayılarıyla (18 sınıf x 3 tur, 0,65): 0.20.0 %80, yeni ve taşsız %83, altı taş I. kademe %96, III. kademe %94 zafer. 2-5 kişilik takım 0,35: taşsız %78, I. kademe %97.

7. Hata incelemesi bitti (üç ajan buldu, üçü denetledi), on beş gerçek hata düzeltildi, her biri için sınama var. Kayıt: taşlar ayrı dosyada (`progress_stones.cfg`), son 12 turun altını ve taşı iki kez ödenmez, `-- open` ile denenen dizilim kaydı bozmaz; tur yarıda kalınca da odaya yeni taşlar bildirilir. Kurallar: yıldız taşı sonradan vuran E ve R'leri de genişletir (Barbar, Keşiş, Sürgün, tuzak, totem, kol, ordu...), akuamarin yeteneğin kısa yavaşlatmasına ezilmez, aytaşı kanca, kanat ve vebada işler, Deniz Kâhini'nin çağırdığı kollar E sayılır, kan taşı kralın kalkanında da can verir. Eskiden beri olan bir hata da çıktı: Barbar'ın inişi iki kez vuruyordu. Artık bir kez ama iki kat vurur (kart 65 yerine 130 yazar, güç aynı). Bütün testler yine geçti, üç kişilik gerçek oda `repairs 0`.

8. Beş ajan 1, 2, 3, 4 ve 5 kişilik turları elle oynadı, bulduklarını beş ajan denetliyor. Düzelen: Kehribar çok güçlüydü (R'nin beklemesini tek taşla %40 kısaltıyordu) ve Barbar, Suikastçı, Kan Lordu'nu üç taşla neredeyse hep dokunulmaz yapıyordu; artık tavanı %15/20/26, bu üç yetenekte hız taşları %40'ı kadar işler ve Yıldıztaşı süreyi uzatmaz (`Stones.SHELTERS`). Kantaşı dolu canda hakkını yakmaz; İnci öteki kalkanların üstüne biner, önce o harcanır, kendi süresinde söner; Oniks'in bedeli yetenekten sonra alınır (geri sarma ve Mucize geri vermez); Gül Kuvarsı yazdığı kadar ekler; Yıldıztaşı Rahip'in şifa alanını da büyütür; Kaplangözü ve Ametist çarpar ama payları küçüldü; Çakmaktaşı, Zümrüt, Yeşim güçlendi, taşların kendi hasarı seviyeyle daha çok büyür; Opal hasarını söyler.
9. **Çeşitlilik:** taşlar da kartlara karışır (`Stones.CALLS`: her taş bir silahı ve bir pasifi üç kat sık getirir) ve her sınıfın üç "yatkın pasifi" var (`Traits` `calm`); ikisi de kahraman sayfasında yazar. Zarla geri yollanan kart hemen gelmez; kimsenin silahının vermediği türün pasifi önerilmez.
10. Her taş ne kazandırdığını söyler: Tab'da ve sonuç ekranında imleç üstündeyken (`Sockets.gave`, `Stones.MEASURE`; geçmişte `given`).
11. Denetçilerin kalan kararları ve ikinci kod incelemesi uygulandı: hasar görmemiş inci yeniden kullanınca yenilenir, iki inciden küçüğü uzun sürüyorsa büyüğün yerini alır (`PlayerState.pearl_to`), kalkanı veren doğru yazılır, Kan Sınaması ilk öldürmeden sayar, Rahip'in Mucize'si de `SHELTERS` içinde. Fener Bekçisi 12 turda %33'te kalıyordu; özellikleri düzeldi (+%12 fiziksel, +%12 süre), %58.
12. Yeni sayılarla denge (tek kişi, Macera, 0,65): taşsız %85, I. kademe %98, III. kademe %94. İkinci ajan turu (1-5 kişi) ve takım ölçümü sürüyor.
13. İkinci ajan turunun gösterdiği: yalnızca E ya da R'yi güçlendiren beş taş (Obsidyen, Lal, Aytaşı, Gül Kuvarsı, Oniks) ötekilerden 5-10 kat zayıftı. Sayıları 1,6-2 katına çıktı; aynı yetenekte birden çoğu artık çarpılmaz, **toplanır** (`Horde._gem`), yoksa üçü birden aşırı olurdu. Ejderha Balistası %14 zayıfladı (fiziksel kahramanların hepsinde hasarın %40'ıydı), hiç iş yapmayan altı silah güçlendi (hale, buz halkası, alev boynuzu, zehirli iz, golem, peri). Bir pasifi taş artık 4 değil 2,5 kat çağırır: her iki ekranda bir aynı pasif geliyordu. **12'deki ölçümler bu değişiklikten öncedir**, yenisi sürüyor.

**Kalan:** takım ve Zor ölçümü, ikinci ajan turunun sonucu, gerçek oda denemeleri, derleme, yayın (notun taslağı hazır), notlar.
**Dikkat:** `game/override.cfg` benim geçici dosyam (pencereyi ekran dışında, odaksız açar); commit'e girmez, derlemeden önce silinir.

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
