# Swarm prototipi

Yukarıdan bakılan 3D sürü hayatta kalma oyunu; MMORPG sınıfları, 1-5 kişi. Godot 4.7.2, GDScript.

**Yeni sohbete başlarken:** oyun üzerinde çalışacaksan önce [handoff.md](handoff.md) dosyasını oku. Geçmiş, kararlar, denge sayıları, bilinen sorunlar ve sıradaki işler orada. Önemli bir iş bitince ikisini de güncelle: durum ve sayılar handoff.md'ye, kalıcı kurallar buraya.

## Kullanıcıyla çalışma

- Türkçe ve sade yaz. Ne değişti, oyunda nasıl görünür, ne denenmedi: açıkça söyle.
- Onaylananlara istenmeden dokunma: sürü bölümünün zorluğu, karakter hızı, kamera.
- Dosya indirmeden, kredi harcayan araç (Tripo) kullanmadan önce sor. Çok ajanlı çalışma (ultracode) yalnızca kullanıcı isterse.
- Dengeyi botlarla ölç ama son söz kullanıcının oynayış izlenimi.
- Her teslimde testleri çalıştır, yeni sürümü derle ve çalıştırma komutunu ver.

## Kurallar

- Oyun `game/` içinde. `perf-test/` bitmiş bir ölçüm, üstüne bir şey kurma.
- "Swarm" yalnızca çalışma adı. Riot isimleri, görselleri, sesleri, harita düzenleri kullanılmaz. Oyun içi metin Türkçe.
- `game/sim/` bütün kuralları tutar; node, girdi, çizim içermez. `RunSim.tick(commands)` saniyede 60 kez, oyuncu başına bir `PlayerCommand` ile ilerler.
- `game/view/` ve `game/ui/` kuralları yalnızca okur. Tek istisna `Gems.dirty`.
- Denge sayıları `game/data/` içinde; sınıfların başlangıç değerleri `sim/player_state.gd` ve `sim/*_hero.gd` içinde.
- Oyuncular her zaman bir listedir. Düşmanların kalıcı `uid`'si vardır.
- Sıradan düşmanlar paketlenmiş dizidir, MultiMesh ile çizilir, 30 Hz düşünür. Onlara node ya da fizik gövdesi verme.
- Boss aynı dizilerde tek kayıttır (`Boss.INDEX`). Balyoz ve diken gibi alan saldırıları önce yerde gösterilir.
- Bir sınıf = `sim/` içinde durumsuz bir `Hero` alt sınıfı (silah, pasif, E, R), metni `data/hero_info.gd`, kartları `data/upgrades.gd`, görünüşü `CharacterRig.hero_mesh`, hareketi `view/*_motion.gd`. Her sınıfın kendi pasifi olur.
- Ham Mixamo FBX dosyalarını projeye koyma.

### Co-op'u bozmamak için

Her bilgisayar oyunun tamamını kendisi hesaplar, ağdan yalnızca tuşlar geçer. Bu yüzden:

- `sim/` ve `data/` içinde `sin`, `cos`, `atan2`, `angle_to`, `rotated`, `from_angle`, `pow`, genel `randf`/`randi` ve saat **kullanma**. Yerine `Exact` ve sim'in kendi rastgele üreticileri.
- Yeni durum, `Snapshot`'ın ulaşabildiği bir nesnenin değişkeni olmalı.
- Arkadaşlara verilen her sürümde `game/project.godot` içindeki `config/version` değerini artır.
- Ağdan gelen baytlar yabancıdan gelebilir: önce uzunluğu denetle, asla nesne çözme.

## Komutlar

Godot PATH'te değil:
`G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"`

`game/` içinden, `$G --headless --path .` ile. Yeni kopyada önce `--import`. Her çalıştırmaya `timeout` koy; hata veren betik kendiliğinden kapanmaz.

| Ne | Komut |
|---|---|
| Kurallar | `--script res://tests/test_sim.gd` |
| Tuşlar, menüler | `--script res://tests/test_input.gd` |
| Hareket ile kural uyumu | `--script res://tests/test_motion.gd` |
| Ağ, kötü hatta 5 oyuncu | `--script res://tests/test_net.gd` |
| Shader'lar (`SHADER ERROR` ara) | `--script res://tests/compile_shaders.gd` |
| Gerçek oda, ayrı programlar (`repairs 0` olmalı) | `sh tests/room.sh [saniye] [kişi] [gecikme] [kayıp]` |
| Tek kişilik denge | `sh tests/balance.sh` |
| Takım dengesi | `timeout 200 sh tests/party.sh [tohum]` |
| Tek tur ya da boss | `--script res://tests/balance.gd -- seed=2 skill=2 assist=0.65 hero=1 boss_level=40` |
| Derleme | `--export-release Windows build/SwarmPrototype.exe` |

Resim çekmek için `--headless` olmadan: `-- bot seed=2 skip=150 shots=<klasör> every=1 quit=8`. Görsel bir iş yaptıysan resme mutlaka bak; testlerin görmediği hataları hep orada bulduk.

- Bağımsız testleri aynı anda çalıştır. Hız ölçümlerini tek başına yap, yoksa sonuç yanıltır.
- Bu bilgisayarda kullanıcının başka Godot süreçleri olabilir ("beylikler" projesi). Yalnızca kendi başlattığını kapat.
- Oyun açıkken derleme exe'nin üstüne yazamaz; önce açık mı diye bak.
