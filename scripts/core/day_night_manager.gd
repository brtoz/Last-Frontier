extends Node
## Gündüz/gece döngüsü (GDD 4). Gün 1 gündüzle başlar.

enum Phase { DAY, NIGHT }

var day := 1
var phase: Phase = Phase.DAY
## İçinde bulunulan evrede geçen süre (saniye).
var phase_time := 0.0
var day_length := Balance.DAY_LENGTH_SEC
var night_length := Balance.NIGHT_LENGTH_SEC
## Test için hızlandırma çarpanı.
var time_scale := 1.0
var running := true
## Gece tutma (KARARLAR 38): true iken gece bitmez, saat şafaktan hemen önce bekler (ör. final
## dalgası temizlenene kadar). Güvenlik için en fazla `night_hold_max_sec` (oyun süresi) tutulur.
var night_hold := false
var night_hold_max_sec := Balance.NIGHT_LENGTH_SEC * 2.0
var _night_held := 0.0

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	EventBus.day_started.emit.call_deferred(day)

func _process(delta: float) -> void:
	if not running or GameState.is_game_over:
		return
	phase_time += delta * time_scale
	if phase == Phase.NIGHT and night_hold and phase_time >= night_length:
		_night_held += delta * time_scale
		if _night_held < night_hold_max_sec:
			phase_time = night_length - 0.001
			return
		night_hold = false
	if phase_time >= current_phase_length():
		_night_held = 0.0
		phase_time = 0.0
		if phase == Phase.DAY:
			phase = Phase.NIGHT
			EventBus.night_started.emit(day)
		else:
			phase = Phase.DAY
			day += 1
			EventBus.day_started.emit(day)

func is_night() -> bool:
	return phase == Phase.NIGHT

func current_phase_length() -> float:
	return day_length if phase == Phase.DAY else night_length

## 0..1 arası: evrenin ne kadarı geçti.
func phase_progress() -> float:
	return clampf(phase_time / current_phase_length(), 0.0, 1.0)

## 0..24 arası saat; gündüz 06:00-20:00, gece 20:00-06:00 olarak gösterilir.
func clock_hours() -> float:
	if phase == Phase.DAY:
		return 6.0 + phase_progress() * 14.0
	return fmod(20.0 + phase_progress() * 10.0, 24.0)

## Test ve hata ayıklama için: şu anki evreyi hemen bitirir.
func skip_phase() -> void:
	phase_time = current_phase_length()

func reset() -> void:
	day = 1
	phase = Phase.DAY
	phase_time = 0.0
	time_scale = 1.0
	running = true
	night_hold = false
	_night_held = 0.0

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "day_night"

func get_save_data() -> Dictionary:
	return {"day": day, "phase": phase, "phase_time": phase_time}

func load_save_data(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	phase = int(data.get("phase", Phase.DAY)) as Phase
	phase_time = float(data.get("phase_time", 0.0))
	if phase == Phase.DAY:
		EventBus.day_started.emit(day)
	else:
		EventBus.night_started.emit(day)
