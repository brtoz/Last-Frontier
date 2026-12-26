# Son Sınır

Zombi salgınından sonra küçük bir topluluğu hayatta tutmaya çalıştığın, 2D yandan görünümlü, hikâye odaklı bir hayatta kalma ve koloni yönetimi oyunu. Android için Godot 4 ile geliştirildi.

Önce lidersin: yönetir, karar verir, gerektiğinde sınırlı mermiyle savunmaya katılırsın. Gündüz keşfeder, kaynak toplar, insanları kurtarır ve yerleşimi büyütürsün. Gece zombi sürüleri saldırır ve hazırlığın sonucu belli olur.

> İnsanlığı kurtarmak için savaşmak zorunda değilsin. Onları hayatta tutmak zorundasın.

## Özellikler
- **Gündüz/gece döngüsü:** Gündüz keşif ve hazırlık, gece giderek büyüyen saldırılar.
- **Dokuz bölge:** Kasaba, orman, askerî kontrol noktası, hastane, sanayi, yer altı tesisi, şehir merkezi ve son sığınak. Köprü onarımı, barikat ve anahtar kart gibi engellerle açılır.
- **Birlikler:** İşçi, asker, doktor ve mühendis. Hepsi kendi yapay zekâsıyla çalışır. Askerler gündüz duvarın dışında çalışan köylülere eşlik eder, peşine taktıkların keşifte seni korur.
- **Keşif:** Sandıkların verdiği doğrudan depoya girer ve ekranda görünür; bulduğun kişiler yerleşime katılır, yer yoksa kampta bekler.
- **İnşa:** Belirlenmiş noktalarda inşa ve seviye atlatma. Duvar, kule, depo, çiftlik, atölyeler, hastane ve araştırma masası gibi binalar.
- **Ekonomi:** Odun, metal ve yiyecek; ilgili binalarla mühimmat, ilaç ve yakıt.
- **Teknoloji ağacı:** Savunma, üretim, sağlık, mühendislik ve askerî dallar.
- **Zombiler:** Walker, Runner, Brute, Spitter ve özel bir düşman.
- **Hikâye:** On bölüm, iki önemli karar ve iki farklı final. Diyaloglar, bulunan belgeler ve telsiz yayınlarıyla anlatılır.
- **Diğer:** Türkçe ve İngilizce. Otomatik ve elle kayıt. Dokunmatik kontroller. Ücretsiz ve reklamsız; hiçbir veri toplanmaz.

## Geliştirme
Gereken: [Godot 4.4.1](https://godotengine.org/) (standart sürüm). Android paketi için JDK 17 ve Android SDK gerekir.

| Komut | Ne yapar |
|---|---|
| `tools/check.sh` | Projeyi ekransız açar, betik hatalarını yakalar ve ana sahneyi çalıştırır. Godot yoksa indirir. |
| `tools/test.sh` | `tests/test_*.gd` testlerini çalıştırır. |
| `tools/export_android.sh apk\|aab\|aab-release` | Android APK ya da AAB üretir. Yayın imzası ortam değişkenleriyle verilir; anahtar depoda tutulmaz. |

Projeyi Godot editöründe açmak için `project.godot` dosyasını seç. Oyun sahnesi `scenes/world/test_map.tscn`, ana menü projenin ana sahnesidir.

## Belgeler
- `docs/gdd/gdd.md`: Oyun Tasarım Belgesi (GDD).
- `docs/HIKAYE.md`: Hikâye ve karakterler.
- `docs/ART-BIBLE.md`: Görsel standartlar.
- `docs/MIMARI.md`: Sistemler arası sözleşmeler ve klasör düzeni.
- `docs/KARARLAR.md`: Onaylanmış tasarım kararları.
- `docs/YAYIN.md`: Google Play yayın rehberi.
- `docs/bolumler/`: Geliştirme planları, görev tanımları ve raporlar.
- `docs/KURALLAR.md`: Yapay zekâ destekli geliştirme oturumlarının kod ve çalışma kuralları.

## Durum
- Sürüm 1.0.0 tamam: Android AAB hazır, Google Play yüklemesi bekliyor.
- 1.6.0 geliştiriliyor (1.1.0 ve 1.2.0 ile gelenler dahil):
  - Moral ve enfeksiyon.
  - Hava koşulları.
  - Gizli alanlar ve ekipman.
  - Yeni binalar ve nüfus sınırı.
  - Koşu ve çanta.
  - Ara sahneler ve ses kayıtları.
- Oynanışın yenilenmesi (plan aşamaları, sürüm numarası henüz değişmedi):
  - Aşama 1: köylüler kendiliğinden çalışır, bedel sahada basılı tutarak ödenir, görev satırı ve ok sıradaki işi gösterir.
  - Aşama 2: 5 günde bir duyurulan büyük dalga, 60 zombilik final, lider yalnız dururken ateş eder.
  - Aşama 3: mermi yalnız bedel, ilk günlerde üç kaynak, düşen asker köylü olur, araştırma ve büyük duvar onarımı sahada, yönetim menüsü dört sekme. Ölçümler `docs/KARARLAR.md` 108-112 içinde.
  - Aşama 4: eve yetişemeyen lider ilk yardım noktasında geceler, yerdeki silahlar tek dokunuşla dağıtılır, yıkık yerleşimde uzak hedef bekler (`docs/KARARLAR.md` 113).
  - Aşama 4: keşfin ödülü görünür (sandık ve bulunan kişi), peşteki asker keşifte lideri korur, boştaki asker gündüz dışarıda çalışan köylüye eşlik eder (114).
  - Aşama 4: telsiz ikmali (Karargâh'ın üstünde dolan halka, yiyecek karşılığı metal ve bir kişi; 10. günden sonra büyük ikmal) ve kilometre taşı bonusu (Karargâh seviyesi ve dış duvar halkasında üç bonustan biri) (115).
  - Aşama 4: üç dal birleştirildi; görev satırı ikmali ve bonusu söyler, sonraki bölümlerin hedef ve diyalogları sayıldı, son denge ölçümleri `docs/KARARLAR.md` 116 ve `docs/bolumler/B3-RAPOR.md` içinde.
  - Aşama 4: bağımsız doğrulamanın düzeltmeleri: yolda sabahlayan lider hasarlı yerleşime çağrılır, bir şey bırakmayacak ikmal ödetilmez, final liderin evde karşıladığı ilk gecedir (117).
  - Görünüş (Yön A "Orman kenarı"): dokuz bölge tek sonbahar dünyası gibi çizilir, kaynaklar yığın değil ağaç, araç, raf gibi nesnelerdir, arayüz sadeleşti; menü ve ara sahneler aynı çizimlerden kurulur (118, 119).

Gerçek Android cihaz testleri henüz yapılmadı.

## Lisans
Tüm hakları saklıdır. Ayrıntı için `LICENSE` dosyasına bak.
