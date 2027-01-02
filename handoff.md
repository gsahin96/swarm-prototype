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

**Yayında olan: 0.21.0** (2 Ocak 2027; yayın isteğin içindeydi: "En son bütün işin bittiğinde ajanlar ile oyunu 1,2,3,4,5 kişilik oyna ve oyunu test et ve yayınla"). Yayındaki 0.20.0 kendini gerçek GitHub'dan 27 saniyede buna güncelledi (3 MB). 0.20.0 ile aynı odaya giremez. Kullanıcıdan henüz izlenim yok. 0.20.0'ın özeti (tek parça haritalar, geri itme, resmin üstünde bekleme süresi) notlar/gecmis.md'nin başında.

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

### Süren iş

**Sıradaki:** kullanıcı 0.21.0'ı kendisi deniyor ve sonuçlarına göre yeni sohbette düzeltme isteyecek (2 Ocak 2027). Ana klasörde (`main`) çalış; `vurus-hissi` dalı onun sözünü bekliyor (aşağıda); `tas-sistemi` dalı ve `.claude/worktrees/tas-sistemi` kopyası bitti, içinde `main`'de olmayan bir şey yok. Yayını yine ancak o söyleyince yap.

- **SÜREN İSTEK (2 Ocak 2027, akşam):** Barbar'ı beğendi. Sırasıyla: otomatik nişanda baltanın birden dönmesi; E'de çöküp güç toplama, sıçrama, yeri sarsma; savuruş animasyonu; sonra **Büyücü** (küçük ve ince, rehberin adımlarıyla); sonra `main` ile birleştir ve **yayınla (0.22.0)**. Birleştirme ve yayın için söz verildi, ayrıca sorma.
  - [x] Otomatik nişan: `RunSim._take_aim` (hedefi kalkarken seçer, en çok 7 rad/sn döner, sürüklenirken hiç dönmez; kimse yoksa bekler). Test `test_heavy_auto_aim`.
  - [x] E: 0,4 sn çöker (o sırada yarım hasar alır), sonra sıçrar; toz, taş, titreme, ses `gather`.
  - [x] Savuruş: sağ omuzdan sola düşüp yere saplanır, öteki onu söküp omza çıkarır (`FALLS`, `TEARS` tabloları `view/barbarian_motion.gd`).
  - [x] Büyücü: gövde, duruş, atış, efekt, ses, portre (dalda, tarifi notlar/gorsel.md sonunda). [ ] Gerçek oda, denge. [ ] Birleştirme, derleme, yayın, gerçek adresten deneme.
- **Barbar yeniden yapıldı, kullanıcının denemesini bekliyor** (2 Ocak 2027, dal `vurus-hissi`, kopyası `.claude/worktrees/vurus-hissi`, sürüm 0.21.91, `main` değişmedi, yayınlanmadı). 0.21.90'a (Paladin, Barbar, Suikastçı'da donma ve duruş) "az hissediliyor" dedi. İsteği: tek balta; çok daha yavaş, geniş ve güçlü vuruş; geri itme her canavara bir kez, **havaya kaldırma her vuruşta**; indiği yerde yaratıklar zıplasın, yer titresin; `index.html`'deki adımlar; boyutlar değişsin (Barbar iri ve hantal, Büyücü küçük ve ince). **Yalnızca Barbar**; beğendikçe ötekiler.
  - Yapıldı: 2 m'lik tek balta, 1,42 kat boy ve kendi iskeleti, iki elle ağır savuruş, sallanan yürüyüş, 3 m'lik sıçrayış; kaldırma ve geri fırlatma, ölen baltanın gittiği yana uçar; taş, toz, adım sarsıntısı, vuruş yönünde kamera itmesi, dört ses, iki simge, yeni portre.
  - Denge (botlar, 0,35, Zor, 18 tur): %72 kazanıyor. Eskisi %10'du, Paladin %75, Savaşçı %25. Ayrıntı ve nereden kısılacağı dalın `notlar/gorsel.md` son bölümünde; kural dalın CLAUDE.md'sinde "Havaya kaldırma".
  - Denendi: bütün testler, iki Barbarlı gerçek oda (`repairs 0`, `somebody idle 0`), derlenmiş oyun, kare süresi (Savaşçı ile aynı), resimler. Denenmedi: insan eliyle, sesler kulakla, kral dövüşü resimle, 5 kişiyle.
  - Çalıştırma: `SwarmPrototype.exe -- open progress=user://deneme.cfg` (`game/build/vurus-hissi/` içinden); gerçek kaydına dokunmaz, başka sürümle aynı odaya giremez.
  - Kalan: beğenirse sıradaki sınıf (kendisi Büyücü'yü küçük ve ince diye örnek verdi), sonra `main`'e birleştirme ve yayın; ikisi de onun sözüyle. Paladin ve Suikastçı dalda 0.21.90'daki gibi duruyor.
- **`index.html` incelendi** (2 Ocak 2027, kullanıcı kök klasöre koydu, "incele" dedi; oyunda hiçbir şey değişmedi, dosya depoya eklenmedi). Vuruş ve karakter hissi rehberi: terimler, 47 video, 18 sınıfa hareket önerisi, beş adımlık yapım sırası. Koda dayanan iddiaları denetlendi, çoğu doğru: vuruş donması yok, canavar hep kendi sırtına eğilir, öldüren darbe cesedi itmez, isabet ve ölüm sesi birer tane, yakın dövüşün sıradan vuruşunda sarsıntı yok. Yapılacaksa bilinmesi gerekenler:
  - "18 sınıf da aynı" abartı: bacaklar, oturma (32) ve dönüş (18) ortak, ama on iki sınıfın gövdesi elle yazılmış. En çok benzeyenler Büyücü = Rahip (aynı sınıf dosyası) ve Savaşçı = Barbar = Suikastçı (aynı iki klip, kendi duruşları yok); Sürgün'ün yalnızca savurması ortak. Tablodaki önerilerin bir kısmı (Nekromant, Şaman, Ozan, Fişekçi, Fener Bekçisi) zaten var.
  - Yönlü tepki ve ölüm için sayfanın dediği yetmez: `hits` ve `deaths` hangi silahın ve hangi yönden vurduğunu taşımaz. Doğru yön `Horde.damage`'ın `push`'undadır; vuranın yerinden bulunan yön meteor, sekme ve golemde yanlış çıkar. Canavarın 20 sayısının hepsi dolu, yön bir yere sıkıştırılmalı.
  - Kahramanın donması `HeroMotion.shot`'tan yapılabilir, kurallara dokunmaz. Barbar III. kademede 0,56 sn'de bir vurur, saldırı hızıyla daha da sık: 4 kare ona uzun gelebilir.
- **Oynadığı turlar kayıtlı:** `%APPDATA%/Godot/app_userdata/Swarm Prototype/progress_runs.cfg` (yeniden eskiye; harita, zorluk, süre, herkesin kahramanı, silahları, pasifleri, taşları, hasarı, kimi neyin düşürdüğü). Hata yazıları yanındaki `logs/` içinde. Ona sormadan önce buraya bak. **Yalnızca oku**; arkadaşlarının adları var, depoya ya da notlara yazma.
- **Hangi söz nereye götürür:** "taşlarla çok kolay" ya da "şu taş işe yaramıyor": `data/stones.gd` (`DATA` payları, kademe artışı `GROW`, hasarın seviyeyle büyümesi `growth`). "Yine aynı silahlar geliyor": `Stones.CALL`, `CALL_PASSIVE`, `CALLS`, `Traits` `calm`, `data/upgrades.gd`; önce ve sonra `tests/variety.gd`. "Taş az ya da çok düşüyor": `KNIGHT`, `GATE`, `KING`, `LUCK`. "Şu sınıf zayıf ya da güçlü": `data/traits.gd`. "Seçim ekranı": `ui/heroes_page.gd`. "Ses": `tools/make_sounds.py`. Canavarların zorluğuna istenmeden dokunma.

## 3. Açık konular

**Kullanıcının kararı, dokunma:**

- **Kart duruşları:** turda 70-76 kez. Mıknatıs 4-10 ekranı art arda açar; kurulum 8:20-9:20 arası dolunca yalnızca "Şifa / +25 altın" için bile herkes durur. "Kart kalır" dedi.
- **Beş kişi kolay:** 0.13.0'da 0,65 ile %86; 0.21.0'da 0,35 ile taşsız 6/8, I. kademe taşlarla 8/8. Arkadaşlarıyla oynamadan dokunulmayacak.
- Karakter hızı ve kamera onaylı.

**İstendi, başlanmadı:** hesap (giriş ve bulutta kayıt); taslak mimari.md sonunda. **0.21.0 ile ölçülmedi:** Avlu dışındaki haritalar, Kâbus, taşsız Zor, yükseltmeleri dolu demirciyle taşlar birlikte (bütün ölçümlerde demirci boştu).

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
