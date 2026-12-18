class_name SoundEntry
extends Resource
## Ses tablosunda bir kayıt: aynı kimlik için bir ya da birkaç dosya (rastgele seçilir).
@export var streams: Array[AudioStream] = []
@export var volume_db := 0.0
## Rastgele ton sapması (0 = yok, 0.1 = ±%10).
@export var pitch_jitter := 0.05
## Aynı anda en çok kaç tane çalar (eskisi kesilmez, yenisi çalmaz).
@export var max_instances := 4
## Boşsa çağrının kanalı (SFX / UI / Music / Ambience).
@export var bus: StringName = &""
