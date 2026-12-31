class_name Ayar
extends Resource
## Bütün bölgelerde geçerli kuralların sayıları. Değerler yalnız `data/ayar.tres` içindedir; burada tür ve anlam durur.
## Bir bölgeye özgü olanlar (harita, bedel, dalga, söz) `Bolge`dedir.
## Uzunluk piksel, süre saniye, x=0 karargâhın ortası, + doğu, - batı.

@export_group("Zaman")
@export var alaca: float
@export var erken_tan: float                  ## son zombiden bu kadar sonra gün doğar
@export var gece_en_az: float

@export_group("Lider")
@export var yuru: float
@export var kos: float
@export var soluk: float
@export var soluk_dolma: float
@export var canta: int
@export var varis_canta: int                  ## varış durumu yazılı olmayan eski kayıtta (2.2.0 ve öncesi) sayılan çanta
@export var mermi: int
@export var mermi_dolma: float                ## boş silahın dolma süresi, ortalık sakinken
@export var mermi_dolma_sicak: float          ## aynı süre, `sicak_menzil` içinde zombi varken
@export var sicak_menzil: float
@export var mermi_az: int                     ## bu sayıda beldeki ışık yanıp söner
@export var karargah_yakin: float
@export var lider_menzil: float
@export var lider_aralik: float
@export var lider_isabet: float
@export var sacilan: int                      ## vurulunca saçılan hurda
@export var dokunulmaz: float
@export var kalkma: float
@export var toplama_menzili: float
@export var cep_menzili: float                ## kişi cebindekini bu yakınlıkta verir

@export_group("Ödeme")
@export var odeme_menzili: float
@export var odeme_ilk: float
@export var odeme_ara: float

@export_group("Yapılar")
@export var cekic_gucu: float
@export var ayni_iste: int
@export var duvar_can: Dictionary[StringName, int]
@export var karargah_can: Array[int]          ## karargâh aşamasına göre
@export var karargah_sabah: int               ## karargâhın her sabah kendiliğinden toparladığı dayanım
@export var onarim_hizi: float                ## çekiçli başına saniyede dayanım
@export var sabah_geliri: Array[int]          ## karargâh aşamasına göre

@export_group("Harita")
@export var enkaz_verir: int
@export var kamp_en_cok: int
@export var nufus_az: int                     ## bundan az köylü varsa kamptakilerden biri kapının dışına gelir
@export var nufus_hedef: int
@export var nufus_en_cok: int
@export var gunluk_hurda: int

@export_group("İnsanlar")
@export var koylu_hiz: float
@export var kacis_hiz: float
@export var kacis_menzili: float
@export var silahli_menzil: float
@export var kule_menzil: float
@export var silahli_aralik: float
@export var silahli_isabet: float
@export var av_menzili: float
@export var cep_dolu: int
@export var yatak: int                        ## revirde aynı anda yatan

@export var alarm_uzak: float                 ## lider vurulan yapıdan bu kadar uzaksa çalınan demiri duyar
@export var alarm_ara: float

@export_group("Zombiler")
@export var zombi_can: Dictionary[StringName, int]
@export var zombi_hiz: Dictionary[StringName, float]
@export var ganimet: Dictionary[StringName, int]
@export var vurus_ara: float
@export var vurus_hazirlik: float
@export var dogus: float
@export var liderden_uzak: float
@export var yuva_ipi: float
@export var tukur_menzil: float
@export var tukur_durak: float                ## duvarın bu kadar dışında durur
@export var tukur_hazirlik: float             ## vurulursa bozulur
@export var tukur_kesinti: float              ## bozulunca yeniden hazırlanana dek
@export var tukur_ucus: float
@export var tukur_ara: float
@export var tukur_yaricap: float              ## düştüğü yerin bu kadar yakınındakini vurur
@export var isik_hiz: Dictionary[StringName, float]   ## projektör ışığında hızın çarpanı; `&""` yazılmayan türler için
@export var iri_isik_hasari: int              ## ışıkta ve gündüz bir isabetin İri'den götürdüğü; karanlıkta 1
@export var iri_vurus: int                    ## duvara ve karargâha bir vuruşu
@export var iri_vurus_ara: Vector2            ## vuruşlarının arası: (karanlıkta, ışıkta)
@export var iri_soluk: float                  ## duvarı yıkınca durduğu süre
@export var iri_haber: float                  ## karanlıkta karargâha bu kadar yaklaşınca Kemal seslenir ve o yanı gösterir
@export var zombi_en_cok: int                 ## sahnede aynı anda; fazlası sırada bekler

@export_group("Projektör")
@export var projektor_isik: Vector2           ## baktığı yanda aydınlattığı yer: (karargâhın ortasından en yakın, projektörden en uzak)
@export var projektor_donus: float
@export var kol_suresi: float                 ## çevirmek için düğmeye basılı tutulan süre
@export var kol_menzili: float
@export var isaret_sayisi: int                ## alacakaranlıkta ağır yandan duyulan adım
@export var isaret_ani: float                 ## akşama bu kadar kala

@export_group("Borular ve komşu")
@export var kapak_can: int                    ## boru kapağının dayanımı; altına inince cıvatası düşer: `kapak_gevsek`
@export var kapak_gevsek: int
@export var kapak_vurus: int                  ## çıkmak isteyen zombi kapağa bu kadar vurur, sonra döner
@export var boru_haber: float                 ## çıkıştan bu kadar önce borudan üç vuruş duyulur
@export var boru_ara: float                   ## bir ağızdan çıkanların arası
@export var boru_dogrul: float                ## çıkan bu kadar sürede doğrulur
@export var komsu_kisi: int                   ## bir geceliğine gelen silahlı
@export var komsu_son: float                  ## akşama bu kadar kala kapı kapanır
@export var komsu_aksam: float                ## yuva yokken komşu akşama bu kadar kala parasız yola çıkar

@export_group("Baskın")
@export var baskin_en_az: int                 ## bayrak için gereken silahlı
@export var baskin_kalan: float               ## bayrak için akşama kalması gereken süre
@export var baskin_toplanma: float
@export var araba_hizi: float
@export var baskin_hizi: float                ## takımın yürüyüşü
@export var araba_engel: float                ## bu yakınlıkta zombi varken araba durur
@export var ates_engel: float                 ## yuva uyandıktan sonraki uzaklık: öncü ateş ederken araba ilerlemez
@export var oncu_cekilme: float               ## zombi öncünün yerine bu kadar yaklaşınca öncü arabanın arkasına çekilir
@export var ates_hatti: float                 ## yuva boşalana dek araba ondan bu kadar uzakta durur
@export var lider_geride: float               ## lider bu kadar geride kalırsa takım bekler
@export var lider_yakin: float                ## yuva uyanmadan önce lider bu kadar yakına gelene dek beklenir
@export var lider_bekle: float                ## bu kadar beklenir, sonra eve dönülür
@export var yuva_uyanma: float                ## araba yuvaya bu kadar yaklaşınca
@export var yuva_ara: float                   ## yuvadan çıkan zombilerin arası
@export var kovalama: Vector2                 ## yuva zombisinin (görme menzili, yuvadan en çok uzaklığı)
@export var fitil_engel: float                ## bu yakınlıkta zombi varken fitil ödenmez
@export var fitil_menzili: float              ## fitil bu yakınlıkta ödenir
@export var fitil_gorunur: float              ## fitilin yuvası bu uzaklıktan görünür
@export var fitil_kendi: float                ## liderin hurdası yoksa bir silahlı bu kadar sonra yakar
@export var fitil_sabir: float                ## hurdası varsa bu kadar beklenir
@export var fitil_suresi: float
@export var patlama: float                    ## zombileri öldüren yarıçap
@export var patlama_insan: float              ## lideri ve insanları vuran yarıçap
@export var yuva_odul: int

@export_group("Araç")
@export var koltuk: int                       ## lider ve Ece dışındaki yer
@export var arac_hiz: float
@export var kontak_menzili: float             ## koltuk boşken kontak ancak bu yakınlıkta çıkar
@export var lamba_ara: float                  ## jeneratöre basılı tutunca hurdaların arası
@export var secim_ara: float                  ## iki son yerde hurdaların arası
@export var kontak_ara: float                 ## kontağın hurdaları arası: motor ısınır, vazgeçilebilir
@export var arac_basi: float                  ## lider bu yakınlıktaysa çekiçliler arabanın başında bekler
@export var arac_bekleme: float               ## parça takılınca çekiçliler sıradaki için bu kadar bekler
@export var cekicli_en_cok: int               ## bu kadar çekiçli varken çekiç satılmaz
