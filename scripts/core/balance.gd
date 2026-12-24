class_name Balance
## Genel denge değerleri. GDD 21: kesin değerler prototipte belirlenecek, bunlar başlangıç tahminidir.
## Her bölüm kendi denge değerlerini kendi klasöründe tutar; buraya yalnızca ortak değerler girer.

const DAY_LENGTH_SEC := 180.0
const NIGHT_LENGTH_SEC := 90.0
## 20 odun Karargâh'ı (8) ve iki yakın duvarı (6'şar) tam karşılar; metal iki silaha yeter: ilk halkadaki binalar yalnız
## odun ister (KARARLAR 108). Mermi yalnız silahın ve geliştirmenin bedelidir, 80'i 16 silah eder.
const STARTING_RESOURCES := {
	Const.RES_WOOD: 20,
	Const.RES_METAL: 4,
	Const.RES_FOOD: 10,
	Const.RES_AMMO: 80,
}
const PLAYER_MAX_HEALTH := 100.0
