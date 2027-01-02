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

**Yayında olan: 0.22.0** (2 Ocak 2027; "Bittikten sonra main ile birleştir yayınla, arkadaşlarım da denesin"). Yayındaki 0.21.0 kendini gerçek GitHub'dan 47 saniyede buna güncelledi (2 MB). 0.21.0 ile aynı odaya giremez. 0.21.0'ın özeti (taşlar, iki hasar türü, kahraman sayfası) notlar/gecmis.md'nin başında.

**İstek:** kök klasördeki `index.html` rehberine göre vuruşlar ve karakterler ağırlık kazansın; "barbar gibi karakterler daha cüsseli ve hantalken, büyücü daha küçük ve ince olsun". Sınıf sınıf gidiliyor: **beğendikçe sıradakine geçilir.**

1. **Barbar** (denedi, beğendi): iri gövde, iki elle tek balta; yavaş, çok geniş, çok güçlü. Her vuruş havaya kaldırır, ilki geri fırlatır. Sonra üç isteği daha yapıldı:
   - Otomatik nişanda balta vuruşun ortasında başka yöne dönmez (`RunSim._take_aim`).
   - E: 0,4 sn çöküp güç toplar (o sırada yarım hasar alır), sıçrar, indiği yeri sarsar.
   - Savuruş baştan yazıldı: omuzdan düşüp yere saplanır, sonraki onu söküp omza çıkarır.
2. **Büyücü** (henüz görmedi): küçük ve ince gövde, kendinden uzun asa, yerden hafifçe süzülür; kristal dolarken ışık toplar; füzenin öldürdüğü ışığa dağılır, meteorun öldürdüğü yanarak savrulur; üç yeni ses, yeni portre. Hasarı, canı, menzili değişmedi.
3. **Herkese:** ağır silah isabette bir an durur (`Arsenal.HEFT`: Paladin, Barbar, Suikastçı, meteor). Paladin ve Suikastçı 0.21.90 denemesindeki gibi; kullanıcı o deneme için "az hissediliyor" demişti, baştan yapılmadılar.

**Denge** (botlar, tek kişi, 0,35, Zor, 18 tur): Barbar %78 (eskisi %10), Büyücü %11 (değişmeden önce %17, aradaki bir tur). Karşılaştırma: Paladin %75, Savaşçı %25, Keşiş %12. Büyücü'nün gücüne istenmediği için dokunulmadı; Barbar güçlü bulunursa nereden kısılacağı notlar/gorsel.md'de.

**Denendi:** bütün testler; 5 kişilik gerçek oda (2 Büyücü, 2 Barbar, Paladin; taşlarla, oyun içinde 5:36), derlenmiş oyunla oda dağılmadan iki tur, 3 kişilik kral dövüşü, hepsinde `repairs 0`, `somebody idle 0`; 0.21.0'dan kendini güncelleme (22 sn, 2 MB); kare süresi (Büyücü 5 ms, Savaşçı 6,5 ms; ilk açılışta bir kez 209 ms takıldı, tekrarında olmadı); resimler. **Denenmedi:** insan eliyle (Büyücü ve Barbar'ın son üç değişikliği), yeni sesler kulakla, zayıf bilgisayarda.

**Kullanıcıya sorulacak:** Büyücü istediği gibi küçük ve ince mi, atışı ağır mı hafif mi; Barbar fazla mı güçlü; sıradaki sınıf hangisi. 0.21.0'dan kalan: taşlarla turlar gerçekten farklılaştı mı, altı taşla oyun fazla mı kolay.

### Süren iş

**Sıradaki:** kullanıcı ve arkadaşları 0.22.0'ı deniyor. Beğenirse sıradaki sınıf; tarif ve örnekler notlar/gorsel.md'nin son üç bölümünde. Dallar (`vurus-hissi`, `tas-sistemi`) bitti, `main`'de olmayan bir şey yok. Yayını yine ancak o söyleyince yap.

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
