class_name SoundCatalog
extends RefCounted
## Oyunun kullandığı tüm ses kimlikleri ve kısa tarifleri (koordinatör bu listeyle ses üretir).
## Kaynak tek yerde: `data/audio/sound_bank.tres` bu listeden üretilir (boş SoundEntry), rapor da buradan yazılır.
## Her satır: [kimlik, tür (sfx|ui|music|ambience), en çok eşzamanlı, tarif].

const ENTRIES: Array = [
	# --- İnşaat ve dünya ---
	[&"sfx_build_start", &"sfx", 3, "ahşaba çekiç vuruşu ve testere, inşaat başlangıcı, 0.5 sn"],
	[&"sfx_build_done", &"sfx", 2, "bina tamamlanışı: ahşap çıtırtısı ve kısa umutlu tını, 0.8 sn"],
	[&"sfx_building_collapse", &"sfx", 2, "bina çöküşü: kırılan kereste, enkaz gümbürtüsü, 1.2 sn"],
	[&"sfx_obstacle_cleared", &"sfx", 1, "yolu kapatan enkazın çekilip temizlenmesi, 1 sn"],
	[&"sfx_region_unlocked", &"sfx", 1, "yeni bölge açıldı: kısa, gerilimli ama umutlu tını, 0.8 sn"],
	[&"sfx_cache_open", &"sfx", 2, "terk edilmiş deponun paslı kapağı, menteşe gıcırtısı, 0.7 sn"],
	# --- Kaynak toplama ---
	[&"sfx_gather_wood", &"sfx", 2, "odun toplama: balta darbesi ve kütük sesi, 0.4 sn"],
	[&"sfx_gather_metal", &"sfx", 2, "hurda metal toplama: tıngırtı, 0.4 sn"],
	[&"sfx_gather_food", &"sfx", 2, "yiyecek: konserve ve çuval hışırtısı, 0.4 sn"],
	[&"sfx_gather_ammo", &"sfx", 2, "mühimmat kutusu açma ve mermi şıngırtısı, 0.4 sn"],
	[&"sfx_gather_medicine", &"sfx", 2, "ilaç: hap şişesi ve kutu sesi, 0.4 sn"],
	[&"sfx_gather_fuel", &"sfx", 2, "yakıt: bidon ve sıvı çalkantısı, 0.5 sn"],
	# --- İnsanlar ---
	[&"sfx_rescue", &"sfx", 1, "kurtarma: kısa, sıcak, umut veren iki notalık tını, 0.8 sn"],
	[&"sfx_unit_hurt", &"sfx", 3, "birlik yaralandı: kısa erkek/kadın acı nidası, 0.4 sn"],
	[&"sfx_unit_death", &"sfx", 2, "birlik öldü: boğuk acı ve düşüş, 0.8 sn"],
	[&"sfx_unit_healed", &"sfx", 2, "yara sarma: kısa yumuşak tını, 0.5 sn"],
	[&"sfx_player_hurt", &"sfx", 2, "oyuncu yaralandı: kısa acı nidası, 0.4 sn"],
	[&"sfx_player_death", &"sfx", 1, "oyuncu ölümü: ağır düşüş sesi, 1 sn"],
	[&"sfx_step", &"sfx", 2, "toprak zeminde tek ayak adımı, 0.15 sn (birkaç varyant iyi olur)"],
	# --- Savaş ---
	[&"sfx_rifle_shot", &"sfx", 6, "tüfek atışı, kısa ve kuru, 0.4 sn"],
	[&"sfx_melee_hit", &"sfx", 4, "yakın dövüş darbesi: küt vuruş, 0.25 sn"],
	[&"sfx_zombie_attack", &"sfx", 4, "zombi pençe/ısırık saldırısı, 0.4 sn"],
	[&"sfx_spitter_spit", &"sfx", 3, "Spitter asit tükürmesi: ıslak fışkırma, 0.5 sn"],
	[&"sfx_zombie_death", &"sfx", 4, "zombi ölümü: boğuk inleme ve yere düşüş, 0.7 sn"],
	[&"sfx_denek0_roar", &"sfx", 1, "Denek 0 kükremesi: derin, çatlak, korkutucu, 2 sn"],
	[&"sfx_denek0_death", &"sfx", 1, "Denek 0 ölümü: uzun, derin çığlık ve çöküş, 2.5 sn"],
	[&"sfx_wave_warning", &"sfx", 1, "dalga uyarısı: uzaktan siren/boru, gergin, 2.5 sn"],
	[&"sfx_wave_cleared", &"sfx", 1, "dalga temizlendi: yükselen iki sıcak çan notası, 1.2 sn"],
	# --- Hikâye ve sistemler ---
	[&"sfx_quest_start", &"sfx", 1, "görev başladı: kısa not tınısı, 0.6 sn"],
	[&"sfx_quest_done", &"sfx", 1, "görev tamamlandı: iki notalık yükselen tını, 0.8 sn"],
	[&"sfx_quest_fail", &"sfx", 1, "görev başarısız: alçalan donuk tını, 0.8 sn"],
	[&"sfx_document", &"sfx", 1, "belge bulundu: kâğıt hışırtısı, 0.6 sn"],
	[&"sfx_dialogue_open", &"sfx", 1, "diyalog açıldı: telsiz klik ve hışırtısı, 0.4 sn"],
	[&"sfx_research_done", &"sfx", 1, "araştırma bitti: elektronik bip dizisi, 1 sn"],
	[&"sfx_upgrade", &"sfx", 2, "bina yükseltildi: metalik ve tok onay sesi, 0.7 sn"],
	[&"sfx_vehicle_travel", &"sfx", 1, "araç yolculuğu: motor çalışması ve uzaklaşma, 2.5 sn"],
	[&"sfx_dawn", &"sfx", 1, "gün doğumu: birkaç kuş cıvıltısı ve hafif rüzgâr, 1.5 sn"],
	[&"sfx_nightfall", &"sfx", 1, "gece bastı: uzaktan uluma ve alçak drone, 1.5 sn"],
	[&"sfx_game_over", &"sfx", 1, "Game Over: yavaşça sönen alçak drone, 3 sn"],
	[&"sfx_ending", &"sfx", 1, "final ekranı açılışı: ağır, duygusal tek vuruş ve yankı, 3 sn"],
	# --- Arayüz ---
	[&"ui_click", &"ui", 3, "arayüz düğmesi: kısa mekanik tık, 0.1 sn"],
	[&"ui_deny", &"ui", 1, "yapılamadı (kaynak yetmiyor, kilitli): alçalan iki kısa, tok tını, 0.25 sn"],
	# --- Müzik (döngü; kuyruk-başı pürüzsüz) ---
	[&"music_menu", &"music", 1, "ana menü: sade, kasvetli piyano ve pad, ~90 sn döngü"],
	[&"music_day", &"music", 1, "gündüz: sakin, melankolik akustik gitar ve pad, ~120 sn döngü"],
	[&"music_night", &"music", 1, "gece: gergin, alçak drone ve seyrek vurmalı, ~120 sn döngü"],
	[&"music_story", &"music", 1, "hikâye anı: ağır, duygusal yaylılar, ~90 sn döngü"],
	[&"music_final", &"music", 1, "final: yükselen, kararlı yaylılar ve vurmalı, ~120 sn döngü"],
	# --- Ortam (döngü) ---
	[&"amb_wind", &"ambience", 1, "Başlangıç yerleşimi: hafif rüzgâr, uzaktan metal gıcırtısı, ~40 sn döngü"],
	[&"amb_town", &"ambience", 1, "Terk edilmiş kasaba: rüzgâr, savrulan kâğıt ve tabela gıcırtısı, ~40 sn döngü"],
	[&"amb_forest", &"ambience", 1, "Orman: yaprak hışırtısı, uzak kuş ve böcek, ~40 sn döngü"],
	[&"amb_military", &"ambience", 1, "Askerî nokta: rüzgâr, uzaktan elektrik uğultusu, ~40 sn döngü"],
	[&"amb_hospital", &"ambience", 1, "Hastane: boş koridor yankısı, floresan vızıltısı, damlama, ~40 sn döngü"],
	[&"amb_industry", &"ambience", 1, "Sanayi: uzak makine uğultusu, metal çınlaması, ~40 sn döngü"],
	[&"amb_underground", &"ambience", 1, "Yer altı tesisi: havalandırma uğultusu, damlama, ~40 sn döngü"],
	[&"amb_city", &"ambience", 1, "Şehir merkezi: büyük boş şehir, rüzgâr ve uzak alarm, ~40 sn döngü"],
	[&"amb_shelter", &"ambience", 1, "Son Sığınak: derin beton uğultusu, uzak jeneratör, ~40 sn döngü"],
	[&"amb_night", &"ambience", 1, "gece ortamı: cırcır böceği, rüzgâr, uzakta inleyen zombi sürüsü, ~20 sn döngü"],
	[&"amb_rain", &"ambience", 1, "yağmur: orta şiddette sürekli yağmur, ~40 sn döngü"],
]

## Müzik durumu → kimlik.
const MUSIC := {&"menu": &"music_menu", &"day": &"music_day", &"night": &"music_night",
	&"story": &"music_story", &"final": &"music_final"}
## Bölge → ortam kimliği; `night` ve `rain` özel anahtarlardır.
const AMBIENCE := {&"baslangic": &"amb_wind", &"kasaba": &"amb_town", &"orman": &"amb_forest",
	&"askeri": &"amb_military", &"hastane": &"amb_hospital", &"sanayi": &"amb_industry",
	&"yeralti": &"amb_underground", &"sehir": &"amb_city", &"siginak": &"amb_shelter",
	&"night": &"amb_night", &"rain": &"amb_rain"}

static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in ENTRIES:
		out.append(e[0])
	return out

## Katalogdan boş (dosyasız) kayıtlı bir SoundBank kurar.
static func make_bank(with_streams := false, stream: AudioStream = null) -> SoundBank:
	var bank := SoundBank.new()
	for e in ENTRIES:
		var se := SoundEntry.new()
		se.max_instances = int(e[2])
		se.bus = &"Music" if e[1] == &"music" else (&"Ambience" if e[1] == &"ambience" else (&"UI" if e[1] == &"ui" else &""))
		if e[1] == &"music" or e[1] == &"ambience":
			se.pitch_jitter = 0.0
		if with_streams and stream != null:
			se.streams = [stream]
		bank.entries[e[0]] = se
	bank.music = MUSIC.duplicate()
	bank.ambience = AMBIENCE.duplicate()
	return bank
