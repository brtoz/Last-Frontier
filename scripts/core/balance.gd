class_name Balance
## Genel denge değerleri. GDD 21: kesin değerler prototipte belirlenecek, bunlar başlangıç tahminidir.
## Her bölüm kendi denge değerlerini kendi klasöründe tutar; buraya yalnızca ortak değerler girer.

const DAY_LENGTH_SEC := 180.0
const NIGHT_LENGTH_SEC := 90.0
const STARTING_RESOURCES := {
	Const.RES_WOOD: 10,
	Const.RES_METAL: 0,
	Const.RES_FOOD: 10,
	Const.RES_AMMO: 40,
}
const PLAYER_MAX_HEALTH := 100.0
