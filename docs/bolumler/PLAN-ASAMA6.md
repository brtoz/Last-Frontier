# Bölme Planı: Aşama 6 (Hikâye ve İlerleme) (onay bekliyor)

Kapsam: GDD 19 Aşama 6 (ana ve yan görevler, diyalog sistemi, teknoloji ağacı, bölge açma, final senaryosu) ve kullanıcı kararları: hikâye taslağı (`docs/HIKAYE.md`), kalan 5 bölgenin tamamı, araştırma binası + süre, Brute ve Spitter bu aşamada.
Ayrıca GDD 8.3 bina geliştirme ile 15.3 İnşaat ve 15.4 Görev ekranları da kapsamda.
Kapsam dışı: ses ve müzik (GDD 14), gerçek sprite'lar (Pixelbolt), APK ve mağaza (Aşama 7).

## Dünya düzeni (öneri)
Mevcut 4 bölge yerinde kalır. Yeni bölgeler iki uca eklenir. Gece dalgaları yine yerleşime ±1900 px'ten gelir.

| Soldan sağa | Bölge | Yaklaşık x | Öne çıkan | Açılma şartı |
|---|---|---|---|---|
| 1 | **Yer Altı Tesisi** | -10500..-7500 | hikâye belgeleri, Denek 0 | Anahtar kart (Bölüm 7) |
| 2 | **Hastane** | -7500..-4000 | ilaç, Dr. Leyla | Hastane yolundaki kilitli kapı (mühendis) |
| 3 | Orman | -4000..-1000 | odun, yiyecek | (mevcut) enkaz |
| 4 | Başlangıç | -1000..1000 | | açık |
| 5 | Kasaba | 1000..4000 | yiyecek, metal | açık |
| 6 | Askerî | 4000..6500 | mühimmat, yakıt | (mevcut) köprü |
| 7 | **Sanayi Bölgesi** | 6500..9500 | metal, yakıt | Bölüm 5 (Askerî kayıtları + araç) |
| 8 | **Şehir Merkezi** | 9500..12500 | yüksek risk, karışık kaynak | Bölüm 8 (Yer Altı kayıtları) |
| 9 | **Son Sığınak** | 12500..14500 | final | Bölüm 9 |

**Araç (öneri, GDD 3.3 ve 7.1'e dayanır):** Harita yaklaşık 25.000 px'e çıkınca yürüyerek (110 px/sn) uç bölgelere gidip dönmek bir gündüzü yiyor. Askerî bölgede bulunan terk edilmiş araç, Usta Kemal tarafından onarılır. Araç gündüz, yerleşimden açık bir bölgenin girişine yakıt harcayarak hızlı yolculuk sağlar. Böylece yakıt da gerçekten kullanılmış olur (şu an toplanıyor ama harcanmıyor).

## Aşama 0: Ortak temel (koordinatör)
- **Hikâye durumu:** `StoryState` autoload. Bayraklar (`set_flag/has_flag`), mevcut bölüm, kararlar (`choice_1`, `choice_2`); kayda girer.
- **Sözleşmeler (`docs/MIMARI.md`):**
  - Görev: hedef türleri EventBus olaylarını dinler; ödül; ön şart bayrakları.
  - Diyalog: `DialogueData` kaynağı. EventBus `dialogue_requested(dialogue)`, `dialogue_finished(id)`.
  - Teknoloji etkileri: `TechManager.modifier(key) -> float`. Bölümler kendi değerlerini bu çarpanla okur (ör. `wall_health`, `production_speed`, `heal_rate`, `ammo_per_shot`).
  - Bina seviyesi: `Building.level`, `BuildingData.levels`.
  - Bölge açma: H'nin `RegionObstacle`'ına "bayrak şartı" türü.
- 5 yeni bölge iskeleti (`Region` sahneleri, kilitli), harita ve sınırlar genişletilir.
- Yeni sinyal blokları ve kayıt kimlikleri, `SaveManager` yükleme sırası.

## Dalga A (paralel, 4 oturum)
| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| M. Görev ve Diyalog | `bolum/gorev` | - | `QuestManager`; görev verisi (`data/quests/`); hedef türleri (topla, kurtar, kur, bölgeye ulaş, belge bul, geceyi geç, bayrak); ana ve yan görev durumu; ödüller; diyalog oynatıcı (veri + olaylar); belge toplanabiliri ve belge arşivi; kayıt; birkaç örnek görev |
| N. Teknoloji ve Gelişim | `bolum/teknoloji` | - | Araştırma Masası binası; araştırma işi (kaynak + gündüz çalışma); 5 dal (Savunma, Üretim, Sağlık, Mühendislik, Askerî), dal başına 3-4 araştırma; `TechManager.modifier` etkilerinin mevcut sistemlere bağlanması; bina seviyeleri (duvar, kule, depo, üretim binaları için 2-3 seviye, kaynak + iş ile yükseltme); kayıt |
| O. Yeni Zombiler | `bolum/zombi2` | - | Brute (yüksek can, binalara ağır hasar), Spitter (menzilli, duvar arkasındaki birlikleri vurur), "Denek 0" (Special Infected, hikâye gecesi); dalga ölçeklemesi gün + hikâye bölümüne göre (GDD 4.3: yalnız can artırarak değil, çeşitlilik ve yön ile); karşılaşma gruplarına uzak bölgelerde Brute/Spitter |
| P. Yeni Bölgeler ve Araç | `bolum/dunya2` | - | 5 yeni bölgenin içeriği (arka plan, kaynak, depolar, karşılaşma noktaları, hayatta kalanlar, özel karakterlerin yerleri, belge noktaları); bayrak şartlı açılma (kilitli kapı, anahtar kart); araç (onarım ve hızlı yolculuk, yakıt) |

## Dalga B (Dalga A birleştikten sonra)
| Bölüm | Dal | - | Kapsam | Bağımlı |
|---|---|---|---|---|
| Q. Hikâye İçeriği ve Final | `bolum/hikaye` | - | `HIKAYE.md`'deki 10 bölümün görev zinciri, diyalog ve belge metinleri, telsiz yayınları, özel karakterlerin yan görevleri, Karar 1 ve 2, final gecesi, iki final ve sonsöz ekranı | M, N, O, P |
| R. Arayüz 3 | `bolum/arayuz3` | - | Diyalog kutusu, Görev ekranı (GDD 15.4) ve belge okuyucu, İnşaat/Geliştirme ekranı (15.3), Araştırma ekranı (teknoloji ağacı), görev takip satırı (HUD), araç yolculuk seçimi | M, N, P |

## Riskler ve notlar
- 4 paralel oturum kullanım sınırına takılabilir (Aşama 5'te iki oturum takıldı). Oturumlar ara commit gönderecek; gerekirse Dalga A ikiye bölünür (önce M + O, sonra N + P).
- Hikâye metni Q'da yazılır, M yalnızca sistemi ve örnek görevleri kurar.
- Simülasyon botu görevleri de takip edecek şekilde genişletilir; uçtan uca "hikâye bitirilebilir mi" denemesi Dalga B entegrasyonunda yapılır.
- Cihazda test yok; APK Aşama 7'de (ya da kullanıcı isterse araya alınır).
