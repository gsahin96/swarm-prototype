class_name Boons
extends RefCounted
## What the commander's tower gives everybody for a short while.

const SECONDS := 15.0
const LIST := {
	&"juggernaut": {"name": "Savaş Arabası", "text": "Dokunulmazsın, çarptığın herkes savrulur. Silahların susar", "icon": "charge_evo"},
	&"overload": {"name": "Taşan Güç", "text": "Alanlar %60 büyür, her silaha +4 mermi", "icon": "flurry"},
	&"gale": {"name": "Fırtına Adımı", "text": "Koşma hızın %60 artar", "icon": "speed"},
	&"fireballs": {"name": "Alev Eller", "text": "En yakın düşmana durmadan ateş topu atarsın", "icon": "keg_evo"},
	&"leech": {"name": "Kan Ziyafeti", "text": "Öldürdüğün her düşman can verir", "icon": "vampire"},
	&"bounty": {"name": "Altın Hasadı", "text": "Öldürdükçe altın düşer", "icon": "midas"},
	&"aegis": {"name": "Ulu Kalkan", "text": "Canının bir buçuk katı kalkan kazanırsın", "icon": "bulwark"},
	&"frostwave": {"name": "Donduran Dalga", "text": "Çevrene art arda dondurucu dalgalar yayılır", "icon": "frost_evo"},
	&"frenzy": {"name": "Çılgın Saldırı", "text": "Silahlar ve yetenekler iki kat hızlanır", "icon": "haste"}}
