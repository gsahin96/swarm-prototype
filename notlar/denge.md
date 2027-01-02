# Denge ölçümleri

Eskiden handoff.md'deydi. En yenisi üstte.

## 10. Denge ölçümü

Araç: `python tools/measure.py <küme>`. Kümeler: `classes`, `maps`, `levels`, `kings`, `smith`, `party`. Seçenekler: `seeds=8 first=101 assist=0.35 heroes=0+3 perks=1 weapons=1 out=dosya.txt`. Tek tur için hâlâ `tests/balance.gd`.

`assist`, alınan hasarın ne kadarının geri verildiği. 0.65, kullanıcının "çok kolay" dediği sürümü 4'te 4 kazandığı için "iyi oyuncu" sayılıyor; ama **sürünün içinde duranları kayırır**. Sınıf karşılaştırırken 0, 0.35 ve 0.65'e birlikte bak. `assist=1` ile kimse ölmez ve saniyede alınan/verilen hasar tablosu çıkar: en az oynayan ölçü odur.

**0.22.0** (2 Ocak 2027, tek kişi, `assist=0.35`, Zor, 18 tur): Barbar %78 (0.21.0'da %10), Büyücü %11 (kuralı değişmedi; önce %17). Barbar'ın gücü havadaki canavarın vuramamasından gelir; ayrıntı notlar/gorsel.md, Barbar bölümü.

**Çapa:** kullanıcının onayladığı 0.6.0, bot ile 0.65'te büyücüde ortanca 6:13 (12 turda 1 zafer), okçuda 6:48 (0 zafer), savaşçıda 9:18 (11'de 2).

### Taşlar, iki hasar türü, sınıf özellikleri (0.21.0, 2 Ocak 2027)

Son sayılarla. Tek kişi: `classes seeds=3`, 18 sınıf x 3 tur, yardım 0,65, Avlu, Macera. Takım: `party seeds=8 assist=0.35`. Taşlı turlarda herkes "Öner"in verdiği altı taşı taşır.

| | Taşsız | I. kademe | III. kademe |
|---|---|---|---|
| Tek kişi, Macera | 48/54 (%89) | 50/54 (%93) | 53/54 (%98) |
| Tek kişi, Zor | | II. kademeyle 22/36 (%61) | |
| 2 kişi | 3/8 | 7/8 | |
| 3 kişi | 6/8 | 8/8 | |
| 4 kişi | 7/8 | 5/7 | |
| 5 kişi | 6/8 | 8/8 | |
| Takım, toplam | 22/32 (%69) | 28/31 (%90) | |

- 0.20.0 aynı ölçümde tek kişi %80 (54 tur). Yani taşsız oyun da biraz kolaylaştı (%80 → %89); tek kişide taş takmak 54 turda 2, III. kademeye çıkmak 3 zafer daha ekledi, bu farklar rastlantı olabilir. Takımda fark belirgin (%69 → %90), ama yalnızca I. kademe ölçüldü. Sürünün zorluğuna dokunulmadı (onaylı); kullanıcı kolay bulursa önce taşların payı kısılır.
- **Bu turların hepsinde demirci boştu.** Yükseltmesi olan gerçek oyuncuya oyun bu sayılardan daha kolay gelir; dolu demirciyle taşlar birlikte ölçülmedi. Avlu dışındaki haritalar, Kâbus ve taşsız Zor da 0.21.0 ile ölçülmedi.
- Sınıf başına 3 tur azdır: tek tek sınıflar arasındaki fark rastlantı olabilir. Zor'da en zayıflar Büyücü, Keşiş, Kan Lordu, Sürgün (ikişer turda 0). Kan Lordu kralı en geç öldüren (taşsız 263 sn).
- Takım ölçümünde bir tur (4 kişi, 7. tohum) sonuç yazmadan kapandı. Aynı tur sonradan altı kez oynatıldı, altısı da aynı sonuçla bitti; öteki 261 turda görülmedi, Windows çökme kaydı yok. Nedeni bilinmiyor. `tools/measure.py` artık sonuçsuz biten süreci çıkış koduyla yazar.
- **Taşların hasar payı** (bütün hasarın yüzdesi, tek kişi): Yakut 1,4-1,5, Opal 1,0-1,6, Çakmaktaşı 1,1; ötekiler yeteneği güçlendirdiği için kendi satırında görünmez.
- **Çeşitlilik** (`tests/variety.gd`, ilk kartı seçen bot, ortak silah oranı): aynı sınıf ve aynı taşlar %27-30, aynı sınıf başka taşlar %20-22, başka sınıf %17. Pasiflerde %56-69, %51-53, %42-43: pasifler hâlâ birbirine benziyor.
- **Silahlar:** Ejderha Balistası evrimde 135'ten 116'ya indi (fiziksel kahramanlarda hasarın %40'ıydı). Güçlenenler: hale, buz halkası, alev boynuzu, zehirli iz, golem, peri.
- **Fener Bekçisi** 12 turda %33'ten %58'e çıktı (+%12 fiziksel, +%12 süre, -%25 yetenek).
- **Dokunulmazlık:** hız taşları Kan Lordu, Barbar, Suikastçı ve Rahip'in koruyan yeteneklerinde %40 işler. Taşlar saklı geçen süreye 5-12 puan ekler; neredeyse sürekli saklanma yine yalnızca Zaman Kırığı + Zamansız birlikteyken olur (taşsız da %73-91).
- **Kare süresi:** 0.20.0 ile aynı kareler, aynı üçgen sayısı; en yavaş %5 ikisinde de 15-29 ms (bu ölçüm ekran kartının hızına göre oynuyor).

### Tek parça haritalar (0.20.0, 2 Ocak 2027)

Eski (0.19.0 çizgileri) ve yeni haritalar, aynı kurallar, aynı tohumlar: `maps seeds=2 heroes=0+1+2+3+5+8 maps=1+...+8 assist=0.5 lag=0.5`, tek kişi, Macera, harita başına 12 tur. Avlu değişmedi, ölçülmedi.

| | Çöl | Mahzen | Kale | Ada | Liman | Orman | Çarklar | Katedral | Hepsi |
|---|---|---|---|---|---|---|---|---|---|
| Zafer, eski | 10 | 7 | 6 | 10 | 8 | 6 | 7 | 4 | 58/96 |
| Zafer, yeni | 9 | 8 | 7 | 7 | 7 | 6 | 9 | 7 | 60/96 |
| Ortanca, eski | 12:05 | 11:51 | 10:20 | 12:10 | 11:44 | 10:47 | 11:00 | 7:55 | |
| Ortanca, yeni | 11:57 | 12:20 | 11:55 | 11:33 | 11:42 | 10:42 | 12:09 | 11:42 | |

Toplam zorluk aynı. Harita başına 12 tur az: tek tek farklar rastlantı olabilir. En belirgini Katedral (koridorlar kalkınca biraz kolay) ve Gök Adası (adalar arası kaçış kalkınca biraz zor); haritalar birbirine yaklaştı.

### Geri itme (0.20.0, 2 Ocak 2027)

Aynı tohumlar, aynı botlar (`lag=0.3`), Macera, dokuz harita; birinci oyuncu tura 5. kademe çanla başlar, yani etkisi olabildiğince büyük. Eski çan (6 m kısa itme) ile yenisi (savurma):

| | Zafer | Krala varan | Ortanca tur | 5-10 dk alınan hasar / sn | Çanın hasar payı |
|---|---|---|---|---|---|
| 1 kişi, yardım 0,65, eski | 18/24 | 19 | 12:20 | 4,8 | %18 |
| 1 kişi, yardım 0,65, yeni | 19/24 | 21 | 12:28 | 4,1 | %19 |
| 3 kişi, yardım 0,35, eski | 7/16 | 7 | 7:33 | 3,8 | %33 |
| 3 kişi, yardım 0,35, yeni | 9/16 | 9 | 11:44 | 3,9 | %36 |

Fark bu kadar turun rastlantısından küçük; yön olarak biraz kolaylaştırıyor. Çan zaten 37 saniyede bir çalıyor: daha sık vuran bir yeteneğe savurma verilirse yeniden ölçülmeli.

### 0.19.0 sonuçları (2 Ocak 2027)

Demirci boş, Macera. **Kral dövüşü** (`tests/king.gd`, 45. seviyeden başlar, botlar uyarıyı 0,5 sn geç fark eder ve şartların dörtte birini çok geç anlar; yardım yok, kişi başına 9 dövüş, her haritada bir):

| Kişi | Zafer | Kazanılan dövüşün ortancası | Dövüş başına yapılamayan / yapılan şart |
|---|---|---|---|
| 1 | 8/9 | 193 sn | 1,1 / 4,2 |
| 2 | 5/9 | 210 sn | 2,6 / 3,1 |
| 3 | 6/8 | 220 sn | 1,8 / 4,6 |
| 4 | 9/9 | 196 sn | 1,8 / 4,2 |
| 5 | 8/9 | 175 sn | 2,8 / 3,3 |

Ondan sonra iki kişinin kral canı 1,8 → 1,7, Kan Kontesi 1,15 → 1,08 indi; yeniden ölçülmedi. Eski kral botla 1-2 dakikada ölüyordu. Kusursuz bot (`lag=0`) kralda hiç vurulmaz, ölçüye yaramaz.

**Ajanların bulduklarından sonra yeniden ölçüldü** (şartların payları uzadı, her kralın dövüş içinde iki şartı oldu, kralın yelpazesi dibinde tam sayılmaz), aynı botlar, `lag=0.5`, her kişi sayısı 9 dövüş:

| Kişi | Macera | Zor (`lag=0.35`) | Kâbus (`lag=0.35`) |
|---|---|---|---|
| 1 | 9/9 | 2/8 | 0/8 |
| 2 | 7/9 | | |
| 3 | 9/9 | 4/8 | 1/8 |
| 4 | 9/9 | | |
| 5 | 9/9 | | |

Yayınlanan kurallarla (ikinci ajan turundan sonra) Macera bir kez daha ölçüldü: yine 43/45 (2 kişi 7/9, ötekiler 9/9), dövüş başına 1,2-1,8 şart tutmuyor. Deniz Kâhini tek başına, güçlendikten sonra, 0,35 ile 16 turda 6 zafer (%38), Fener Bekçisi 4 turda 2. Kazanılanların ortancası 169-210 sn. Yani kral Macera'da kolay, Zor'da çekişmeli, Kâbus'ta demirci yükseltmesi olmadan neredeyse geçilmez. Kan Lordu tek başına kralda öteki yeni kahramanlarla aynı düzeyde (2/3).

**Tam turlar:**

| Ne | Sonuç |
|---|---|
| Sınıflar tek, 0,35, 4'er tur | Savaşçı, Barbar, Zaman Ustası, Deniz Kâhini %75; Kan Lordu, Sürgün, Fener Bekçisi %50; Fişekçi %25 (önceki 6 turda %67) |
| Haritalar, sekiz sınıf tek, 0,5, geç fark eden bot, 8'er tur | Çöl %100, Avlu ve Liman %75, Adalar, Orman ve Çarklar %62, Mahzen ve Katedral %50, Kale %25 |
| Takım, 0,35, 4'er tur | 2 kişi %50, 3 kişi %75, 4 kişi %25, 5 kişi %75 |

Takımların kaybettiği turların çoğu krala varmadan bitti; sürü bölümünün sayılarına dokunulmadı (kullanıcı onaylamıştı). 4-8 turluk sonuçlar yalnızca kaba bir fikir verir. Tam turlarda Zor ve Kâbus ölçülmedi.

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

### Takım zorluğu ([game/data/party.gd](../game/data/party.gd))

| Kişi | Düşman sayısı | Can | Hasar | Kara Şövalye canı | Kral canı | Kral darbesi | XP bölünmesi |
|---|---|---|---|---|---|---|---|
| 2 | 1,63 | 1,9 | 1,42 | 2,3 | 1,7 | 1,12 | 1,6 |
| 3 | 2,25 | 2,9 | 1,7 | 3,7 | 2,6 | 1,2 | 2,05 |
| 4 | 2,8 | 3,8 | 1,92 | 5,2 | 3,7 | 1,27 | 2,45 |
| 5 | 3,25 | 4,6 | 2,1 | 6,8 | 4,9 | 1,33 | 2,7 |

Aynı anda en çok 700 düşman (0.15.0'da 950). Düşman sayıları 0.16.0'da %10 düştü, çünkü tek kişinin hedefi (`Waves.TARGET`) aynı oranda arttı; takımda sayı aynı kaldı. Daha az canavar öldüğü için kristaller 1,3 kat sayılır (`Waves.WORTH`).
