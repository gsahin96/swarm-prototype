class_name Talk
extends RefCounted
## Who says what when something happens. {icon, tone, name} and lines to choose from.

const WHO := {
	"knight": {"name": "Komutan Aybars", "icon": "hero2", "tone": Color(0.45, 0.7, 1.0)},
	"sage": {"name": "Bilge Ilgın", "icon": "wisdom", "tone": Color(1.0, 0.8, 0.35)},
	"curse": {"name": "Lanetli Ses", "icon": "kills", "tone": Color(1.0, 0.35, 0.5)}}

## What the commander says at the start on each map, besides the lines for everywhere.
const PLACE: Array[Array] = [
	["Bu avluda krallar yürürdü. Tapınağa sırtını verme, arkasından gelirler."],
	["Vahada soluklanabilirsin ama uzun durma, çakallar suyu bilir.", "O kemiklerin arası dar, devler zor geçer. Aklında olsun."],
	["Buzun altındakini uyandırmayalım.", "Tahttakine bakma. Hâlâ bize bakıyor."],
	["Demirhane hâlâ yanıyor. Demek ki içeride birileri var.", "Kapıyı onlar kırmadı. İçeriden kırıldı."],
	["Köprüler dar, kalabalık orada sıkışır. Aklında olsun.", "Rüzgâr kapılarına bas, seni adadan adaya atar."],
	["Suyun altında bir şey dolaşıyor. İskelelerde oyalanma.", "Feneri yakarsan ışığı bizim için döner."],
	["Bu orman nefes alıyor. Köklere basarken dikkat et.", "Peri halkası sahiden çalışıyor. Denedim, üç gün güldüm."],
	["Dişliler hâlâ dönüyor. Kolunu kaptırma.", "Kurma kolunu çevir, yelkovan işimizi görür."],
	["Mumlar yeni yakılmış. Bekleniyormuşuz.", "Büyük çanı çal. Ölüler o sesi sevmez."]]

const LINES := {
	&"start": ["knight", ["Sürü yaklaşıyor. Dağılma, kristalleri topla!", "Buradayım, birlikte dayanacağız.", "On dakika. Sonra kral uyanır."]],
	&"breath": ["knight", ["Arkaları kesildi! Kalanları temizleyin.", "Kısa bir nefes. Kristalleri toplayın!", "Bu dalga bitti. Sıradaki yakında."]],
	&"tower_boon": ["knight", ["Kulemi diktim! Çembere gir, desteğim seninle.", "Mavi kuleye koş, sana güç yolluyorum."]],
	&"tower_task": ["sage", ["Kuleme gel yolcu, sana bir işim var.", "Kadim bir güç mü istiyorsun? Önce kuleme uğra."]],
	&"tower_trial": ["curse", ["Mor kuleye dokunmaya cesaretin var mı?", "Gel... Ödül büyük, bedeli de öyle."]],
	&"boon": ["knight", ["Desteğim sende. Kısa sürer, iyi kullan!", "Şimdi! Üstlerine yürü!"]],
	&"quest_done": ["sage", ["Güzel iş. Kadim güçlerden birini seç.", "Sana güvenmekte haklıymışım."]],
	&"trial_done": ["curse", ["İmkânsız... Al ödülünü ve git.", "Bu yalnızca başlangıçtı."]],
	&"quest_failed": ["sage", ["Olsun. Bir sonraki kulede yine konuşuruz.", "Zaman doldu. Pes etme."]],
	&"warlord_here": ["knight", ["Kara Şövalye bu! Kızıl izlerden uzak dur.", "Zırhı kalın, sandığı dolu. Devirin onu!"]],
	&"ring": ["knight", ["Çevreni sarıyorlar! Bir yerden yar!"]],
	&"stampede": ["knight", ["%p akını! Yana kaç!"]],
	&"boss_coming": ["knight", ["Sürü dağılıyor... Bu iyiye işaret değil."]],
	&"boss_here": ["knight", ["İşte o. Mavi mührü gözle, bizi o kurtaracak.", "Kral uyandı. Son nefese kadar!"]],
	&"seal_here": ["knight", ["Mühür yandı! Biri çembere girsin!"]],
	&"seal_broken": ["knight", ["Sersemledi! Ne varsa üstüne boşalt!"]],
	&"flood": ["knight", ["Alevler kapanıyor! Ortada kalın!"]],
	&"doom": ["curse", ["Vaktiniz doldu...", "Birazdan hepiniz küle döneceksiniz."]],
	&"powder": ["knight", ["Bir barut fıçısı düştü. Mancınık'a taşı!"]],
	&"trebuchet": ["knight", ["Mancınık ateşliyor! Başını eğ!"]],
	&"boss_dead": ["knight", ["Devrildi! Bunu şarkılara yazacaklar."]],
	&"friend_down": ["knight", ["Biri düştü! Yanına git, onu kaldır."]]}
