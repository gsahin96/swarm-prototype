# Handoff: Swarm prototipi

Son güncelleme: 30 Aralık 2026, sürüm **0.6.0**. Bu dosya projenin tüm geçmişini, kararlarını ve durumunu anlatır. Günlük çalışma kuralları [CLAUDE.md](CLAUDE.md) içindedir.

## 1. Proje nedir

League of Legends'ın kaldırılan **Swarm** modunun hissini, klasik MMORPG sınıflarıyla (büyücü, okçu, savaşçı) kendi oyunumuzda yapıyoruz. Yukarıdan bakılan 3D bir sürü hayatta kalma oyunu: silah kendiliğinden vurur, oyuncu hareket eder, E ve R kullanır, seviye atlayınca kart seçer, 10. dakikada boss gelir.

- Motor: Godot 4.7.2 (standart sürüm, .NET değil), dil GDScript.
- Karakterler şimdilik kutu model, hareketler Mixamo'dan.
- Oyun içi yazılar Türkçe.
- "Swarm" yalnızca çalışma adı. Riot'un isimleri, karakterleri, görselleri, sesleri ve harita düzenleri kullanılamaz. Yayınlanırsa ad değişmeli.

## 2. Şu anki durum

Çalışıyor: üç sınıf, 35 güçlendirme kartı, sürü, seçkin düşmanlar, boss, sınıf seçimi, animasyonlar, 2-5 kişilik co-op.

**Kullanıcı henüz denemedi:** R ultisi, boss, pasifler, okçu, savaşçı, animasyonlar, co-op. Bunların dengesini yalnızca botlar ölçtü. Kullanıcının oynayıp onayladığı tek şey büyücünün ilk dengesi (bkz. bölüm 9).

**Hiç denenmedi:** co-op'un farklı bilgisayarlar arasında ve gerçek internette çalışması; modemin kapısının gerçekten açılması (UPnP).

Henüz yok: ses, gerçek modeller, haritada ele geçirilen hedefler, silah evrimleri, kalıcı ilerleme, kayıt, zorluk seçimi, ikinci harita.

## 3. Çalıştırma

Oyuncu sürümü `game/build/SwarmPrototype.exe` (depoda yok, derlenir). Arkadaşlara giden dosya: `game/build/SwarmPrototype-0.6.0.zip` (38 MB, yalnızca exe).

Godot PATH'te değil. `C:\Godot_v4.7.2-stable_win64.exe` bir **klasördür**, içindekiler:

- `Godot_v4.7.2-stable_win64.exe`: editör
- `Godot_v4.7.2-stable_win64_console.exe`: komut satırı ve testler için bu

Derleme, `game/` içinden: `<konsol exe> --headless --path . --export-release Windows build/SwarmPrototype.exe`. Export şablonları kurulu. Yeni bir kopyada önce `--headless --path . --import` çalıştır.

Yararlı seçenekler (`--` sonrasına yazılır): `boss=36` doğrudan boss'a götürür, `hero=archer` menüyü atlar, `bot` botla oynatır, `god` botu ölümsüz yapar, `skip=150` o saniyeye atlar, `shots=<klasör> every=1 quit=8` resim çekip kapanır. Tam liste [game/main.gd](game/main.gd) başında.

## 4. Oyunun içeriği

**Tuşlar:** WASD hareket, fare nişan, E yetenek, R ulti (6. seviyede açılır), C otomatik nişan, 1-2-3 kart seçimi, tekerlek yakınlaştırma, Esc duraklatma (co-op'ta oyun durmaz).

### Sınıflar

| | Büyücü | Okçu | Savaşçı |
|---|---|---|---|
| Can / yenilenme | 100 / 0,4 | 90 / 0,4 | 120 / 0,2 |
| Silah | Füze: 15 hasar, 0,58 sn | Ok: 24 hasar, 0,8 sn, 1 düşman deler, %10 kritik | Kılıç: 19 hasar, 1 sn, 150 derece, 3,3 m; seçkin ve boss'a 2,5 kat |
| Pasif | Büyü Akışı: E veya R sonrası 3 sn %50 hızlı füze | Avcı Adımı: 12 m koşunca dev ok (3 kat hasar, herkesi deler) | Savaş Öfkesi: 90 vuruşta dolar, 5 sn tam daire savurma, %25 hız, can yenileme |
| E | Meteor: 120 hasar, 3,8 m, 6 sn, her zaman fareye | Sıçrayan Atış: 6 m, hasar almaz, 5 ok, 6 sn | Kalkan Hücumu: 8,5 m, hasar almaz, 50 hasar, 8 sn |
| R (45 sn) | Buz Çağı: 11 m, 130 hasar, 3 sn dondurur | Ok Yağmuru: 6,5 m, 4 sn, saniyede 4 kez 20 hasar, yavaşlatır | Meydan Okuma: 10 m içindekileri çeker, 60 hasar, 5 sn %40 az hasar |

Hareket hızı hepsinde 5,6 m/sn. Her sınıfın 10 özel kartı, ayrıca 5 ortak kart var ([game/data/upgrades.gd](game/data/upgrades.gd)). Seviye için gereken XP: `5 + 4l + 0,35l²`.

### Düşmanlar ve akış

- Türler: iskelet (GRUNT), goblin (RUNNER), kırmızı dev (BRUTE), seçkin (ELITE), boss. Sayılar [game/data/enemy_types.gd](game/data/enemy_types.gd).
- Düşman, vurmadan önce türüne göre 0,18-0,45 sn hazırlanır; o arada kaçılabilir.
- Tek kişide hedeflenen düşman sayısı 8'den başlar, 10. dakikada 660 olur. Can, hasar ve hız zamanla artar ([game/data/waves.gd](game/data/waves.gd)).
- İlk seçkin 1:30'da, sonra her dakika.
- **Boss, Kemik Kral (10:00):** sürü dağılır, 3 sn sonra gelir. 24.000 can. Dört hareketi var: balyoz (daire), kemik diken (şerit), kemik parçaları (mermi), yardımcı çağırma. Canı yarıya inince saldırıları sıklaşır, 120 sn sonra çıldırır. Yerdeki uyarılar en az 0,85 sn önce görünür.

## 5. Mimari

Ana fikir: **kurallar görüntüden tamamen ayrı.** `RunSim.tick(commands)` saniyede 60 kez çağrılır; aynı tohum ve aynı tuşlar her zaman aynı sonucu verir. Co-op, ekransız testler ve botlarla denge ölçümü bu sayede mümkün.

| Klasör | İçerik |
|---|---|
| `game/data/` | Denge sayıları ve metinler: düşmanlar, dalgalar, kartlar, sınıf bilgileri, takım zorluğu |
| `game/sim/` | Bütün kurallar. Node, çizim, girdi yok. `run_sim.gd` merkez; `horde.gd` düşman sürüsü; `boss.gd`; `hero.gd` ile `mage_hero.gd`, `archer_hero.gd`, `warrior_hero.gd` |
| `game/net/` | Co-op: `host_session.gd`, `client_session.gd`, `snapshot.gd` (tüm durumu bayta çevirir), `wire.gd` (bayt düzeni), `link.gd` (ENet, oda kodu, UPnP) |
| `game/view/` | Çizim: `run_view.gd`, `hero_view.gd`, `*_motion.gd` (animasyon), `character_rig.gd` (kutu modeller), efektler, `shaders/` |
| `game/ui/` | `hud.gd`, `overlay.gd` (kartlar, duraklatma, son ekran), `room.gd` (menü ve oda), `team.gd` (takım listesi) |
| `game/tests/` | Testler, bot, denge ölçümü |
| `game/tools/` | `bake_mixamo.gd` |
| `perf-test/` | İşi bitmiş hız ölçümü. Üstüne bir şey kurulmaz |

Performans için: sıradan düşmanlar node değil, paketlenmiş dizilerdir ve tür başına bir MultiMesh ile çizilir. Sürü 30 Hz düşünür, aradaki kareleri vertex shader doldurur. Boss da aynı dizilerde tek bir kayıttır (`Boss.INDEX`), bu yüzden bütün büyüler ona kendiliğinden işler.

## 6. Kararlar ve nedenleri

- **Godot, Unity değil:** kullanıcı zaten Godot biliyor, dosyalar metin, komut satırıyla test edilebiliyor. Bu türde Unity'nin örnekleri daha güçlü olduğu için önce hız ölçüldü: 550 ve 1000 düşman rahat geçti, C++ gerekmedi. Klasik yöntem (düşman başına bir node) 550 düşmanda 28 FPS'e düştü.
- **Kutu modeller:** önce his otursun diye. Hareketler Mixamo iskeletinden aktarıldığı için gerçek modellere geçince büyük ölçüde kullanılabilir.
- **Co-op'ta yalnızca tuşlar gönderilir:** 600 düşmanın konumu yerine. Her bilgisayar oyunu kendisi hesaplar, oda sahibi tuşları sıraya koyar.
- **Bağlantı oda koduyla, Steam'siz:** kontrol edildiğinde kullanıcının modemi UPnP destekliyordu ve ortak olmayan bir internet adresi vardı. Bu yüzden **odayı kullanıcının kurması** en kolayı. Bağlantı kurulamazsa yedek plan Steam: GodotSteam GDExtension 4.24 (26 MB, Codeberg), test için uygulama kimliği 480. İndirmeden önce kullanıcıya sorulmalı.

## 7. Co-op nasıl çalışıyor

1. Arkadaş tuşlarını saniyede 60 kez gönderir. Oda sahibi herkesin tuşunu tek bir kareye yazar ve dağıtır. Geciken biri diğerlerini bekletmez.
2. Her bilgisayar kareleri sırayla oynar. Kayıp paketlere karşı onaylanmamış kareler yeniden gönderilir.
3. Saniyede bir parmak izi karşılaştırılır. Fark çıkarsa oda sahibi tüm durumu yollar (`repairs` sayacı). Testlerde bu sayı hep 0 olmalı.
4. Kendi karakterin, gecikme hissedilmesin diye biraz ileride çizilir (`ClientSession.lead`).
5. Kopan oyuncu aynı adla dönerse eski yerini alır. Oda sahibi çıkarsa oyun biter.

Oda kodu 13 karakter: adres, kapı (UDP 24680) ve odanın gizli sayısı. Farklı sürümler birbirini reddeder; sürüm `project.godot` içindeki `config/version`.

Takım kuralları: düşenin yanında 3 sn durunca kalkar (yarım can, 2 sn dokunulmaz). Yardım gelmezse 20 sn, her düşüşte 10 sn fazlası, en çok 60 sn. XP ortak. Kart seçimi 20 sn, sonra rastgele.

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

## 10. Denge ölçümü

Botlarla ekransız, hızlandırılmış turlar oynatılır (`tests/balance.gd`). `assist=0.65`, hasarın %65'ini geri verir ve toplama alanını büyütür; iyi bir insan oyuncunun yerine geçer. Bu değer, kullanıcının "çok kolay" dediği sürümü 4'te 4 kazandığı için seçildi.

- Büyücü ve okçu, `assist=0.65` ile ortanca 6:10 civarı dayanıyordu.
- Savaşçı `assist=0` ile karşılaştırılmalı, çünkü hasarı geri vermek yakın dövüşü kayırır. O ölçümde üçü de 5-6 dakika.
- Savaşçı, destekli botla belirgin şekilde uzun dayanıyor: iyi bir oyuncuya kolay gelebilir. Boss ise onu zorluyor (desteksiz bot üç dövüşün üçünü kaybetti).
- Co-op'ta kaybedilen turlar çoğunlukla 8-10. dakikada bitiyor; 4'er turda kazanılan: 3 kişi 1, 4 kişi 2, 5 kişi 1.
- 2 kişinin son değerleri (can 1,47, hasar 1,22) denenmiş iki ayarın ortasıdır, ayrıca ölçülmedi.
- Bir turun sonucu çok oynaktır. Tek tura bakıp karar verme, en az 4-8 tur koş.

### Takım zorluğu ([game/data/party.gd](game/data/party.gd))

| Kişi | Düşman sayısı | Can | Hasar | Boss canı | XP bölünmesi |
|---|---|---|---|---|---|
| 2 | 1,8 | 1,47 | 1,22 | 2,3 | 1,5 |
| 3 | 2,5 | 1,8 | 1,35 | 3,7 | 1,85 |
| 4 | 3,1 | 2,25 | 1,5 | 5,2 | 2,15 |
| 5 | 3,6 | 2,5 | 1,6 | 6,8 | 2,3 |

Aynı anda en çok 950 düşman.

## 11. Öğrenilen dersler

- **Kalabalık çöküyor:** düşmanlar yalnızca birbirini iterse hepsi tek noktaya yığılır. Önü dolu olan ilerlemeyi bırakıp sıraya girmeli.
- **Geri itme gizli bir zırhtır:** savaşçının her vuruşu düşmanı itince kimse ona vuramıyordu. Can yenileme de küçük sayılarla bile çok güçlü.
- **Olaylar bir tick yaşar:** `hits`, `deaths`, `news` gibi listeler her tick başında temizlenir. Testte hasarı tick dışında verirsen ölüm olayı kaybolur.
- `StandardMaterial3D.vertex_color_is_srgb` bu makinede yüzeyde siyah çizgiler yaptı (4.7.2, RX 6700). Renk mesh üretilirken `srgb_to_linear()` ile çevriliyor.
- Kontrol düğümlerini kodla oluştururken `set_anchors_and_offsets_preset` kullan; `set_anchors_preset` boyutu sıfır bırakıyor.
- Sahneye eklenmeyen node (örneğin üye değişkende `GPUParticles3D.new()`) çıkışta "RID leaked" hatası verir.
- Ekransız pencerenin boyu 64x64. Tıklama testinde `push_input(olay, true)` kullan.
- `SceneTree` betiğinde ilk iş `await process_frame`; yoksa `_ready` çalışmaz. Hata veren betik kapanmaz, bu yüzden her çalıştırmaya `timeout` koy.
- Kapanışta çok sayıda "Unreferenced static string" hatası, süreç süre sınırına takılıp öldürüldü demektir.
- 2000 düşmanda ekran kartı süresi arada 15 ms'ye fırlıyor, nedeni bulunamadı. Oyunu 1000'in üstüne göre tasarlama.
- Dahili tarayıcıdan başlatılan indirme İndirilenler'e hemen düşmeyebilir; birkaç dakika sonra ortaya çıktı.

## 12. Bilinen sorunlar ve riskler

- Arada tek karelik takılma (en kötüsü 70-80 ms) görülebiliyor. Ekran eşitlemesi kapalıyken görülmedi, kesin nedeni bilinmiyor.
- Kamera açısı tahminle seçildi; Swarm'ın gerçek değerleri bulunamadı. Kullanıcı kamerayı beğendi.
- Farklı işlemcilerde kuralların bire bir aynı sonucu verdiği gerçek makinelerde doğrulanmadı. Fark çıkarsa düzeltme sistemi devreye girer.
- Exe imzasız: arkadaşlar SmartScreen uyarısı görür, oda kuran da Windows Güvenlik Duvarı izni görür.
- Godot 4.8 çıktı (10 Aralık 2026). 4.8.1'e kadar 4.7.2'de kalma kararı alındı. Kurulu Godot skill'leri 4.8'i hedefliyor.

## 13. Sırada ne olabilir

Öncelik kullanıcının arkadaşlarıyla yapacağı denemeden gelen geri bildirim. Ondan sonrası için konuşulan seçenekler:

1. Bağlantı sorunu çıkarsa Steam
2. Sesler (vuruş, büyü, ok, boss). Ücretsiz kaynaklar: Kenney (CC0), Sonniss GDC paketi
3. Gerçek modeller: Mixamo karakterleri, KayKit (CC0) veya Tripo
4. Haritada ele geçirilen hedefler ve ödülleri
5. Silah evrimleri, bedelli güçlendirmeler
6. Kalıcı ilerleme, zorluk seviyeleri, ikinci harita

## 14. Araştırma özeti

- Swarm 17 Temmuz - 19 Ağustos 2024 arasında, baştan dört haftalık planlanmış bir etkinlikti. Geri döneceğine dair duyuru bulunamadı. "Süresiz uzatıldı" haberleri büyük olasılıkla ARAM: Mayhem moduyla ilgili.
- Swarm'ı farklı kılanlar: elle ya da otomatik nişan, karaktere özel E ve R, haritada ele geçirilen kuleler, bedelli güçlendirmeler, 15. dakikada boss, co-op.
- Riot'un teknik yazısı: yaklaşık 550 aktif düşman sınırı, tek ortak yol haritası, darboğaz parçacıklar, 4 kişide 8 kat ağ trafiği. <https://www.riotgames.com/en/news/the-tech-behind-swarm>
- Yakın rakipler: Into the Swarm (demosu var), The Spell Brigade, Royal Revolt Survivors, Zotenhold.
- Steam'de satılırsa: 100 dolar başvuru ücreti; oyuncunun gördüğü yapay zekâ üretimi içerik (örneğin Tripo modelleri) bildirilmeli.
- Tripo'nun ücretsiz planındaki çıktılar ticari kullanıma uygun değil.
