# Son Sınır: Çeviri Sözlüğü (TR → EN)

İçerik (`en_content.po`, Y2) ve arayüz (`en_ui.po`, Y1) aynı terimleri kullanmalı. Yeni terim eklerken bu tabloya da yaz.
`tests/test_dil_icerik.gd`, işaretli (✔) terimlerde Türkçe metin terimi içeriyorsa İngilizcenin de karşılığını içerdiğini denetler.

## Çevrilmeyen özel adlar
| TR | EN | Not |
|---|---|---|
| Son Sınır | Son Sınır ✔ | Oyun adı ve hikâyedeki karantina hattı/yayın (KARARLAR 52). Büyük harfli belge metinlerinde `SON SINIR`. |
| SINIR-7 | SINIR-7 ✔ | Tedavinin proje adı. `SINIR-7 / TERS` → `SINIR-7 / REVERSE`. |
| Denek 0 | Denek 0 ✔ | Özel zombi; belge başlığında `DENEK 0`. "Hücre 0" → "Cell 0". |
| Ece, Kemal, Leyla, Selim, Erdem | aynı ✔ | Karakter adları. Dr. Leyla Kaya, Murat Erdem de aynen. |
| Atlas | Atlas ✔ | Şirket adının ilk kelimesi. |
| Brute, Runner, Spitter, Walker | aynı ✔ | Zombi türleri zaten İngilizce. |

## Unvanlar ve hitaplar
| TR | EN | Not |
|---|---|---|
| Lider | Leader ✔ | Oyuncunun hitabı. |
| Usta (Kemal) | Master ✔ | "Usta Kemal" → "Master Kemal"; "Usta, affet." → "Forgive me, Master." "makine ustası" → "mechanic". |
| Yüzbaşı / Yzb. | Captain ✔ / Capt. | |
| Dr. | Dr. | |
| Leyla'nın Notları | Leyla's Notes ✔ | Konuşan adı (KARARLAR 45). Not satırlarında "Notta:" → "Note:", "Altı çizilmiş:" → "Underlined:". |

## Yerler (bölgeler çevrilir)
| TR | EN |
|---|---|
| Başlangıç Yerleşimi | Starting Settlement |
| Terk Edilmiş Kasaba / Kasaba | Abandoned Town / the Town ✔ |
| Orman | Forest ✔ |
| Askerî Kontrol Noktası / Askerî Bölge | Military Checkpoint / Military Zone ✔ (askerî → military) |
| Hastane / Merkez Hastanesi | Hospital ✔ / Central Hospital |
| Sanayi Bölgesi / Sanayi | Industrial Zone ✔ (kısa yerde "Industrial") |
| Yer Altı Tesisi / Yer Altı | Underground Facility / Underground ✔ |
| Şehir Merkezi | City Center ✔ |
| Son Sığınak | Last Refuge ✔ |
| Kuzey Kampı, Liman | North Camp, the Harbor |
| Kontrol Noktası Bravo | Checkpoint Bravo |
| Atlas Biyoteknik (A.Ş.) | Atlas Biotech (Inc.) |

## Binalar
| TR | EN |
|---|---|
| Savunma Duvarı / duvar | Defense Wall / wall ✔ |
| Gözetleme Kulesi | Watchtower ✔ |
| Depo | Depot ✔ ("fabrika deposu" → "factory warehouse") |
| Gıda Üretim Alanı | Farm |
| Araştırma Masası | Research Desk ✔ |
| Mühimmat Atölyesi | Ammo Workshop |
| Mühendislik Atölyesi | Engineering Workshop |
| Hastane | Hospital ✔ |

## Oyun terimleri
| TR | EN | Not |
|---|---|---|
| sığınak (oyuncunun) | shelter | "İlk Sığınak" → "First Shelter". |
| sığınak (Son Sığınak) | refuge | Yayındaki "doğuya, sığınağa" → "head east, to the refuge". |
| yerleşim | settlement ✔ | |
| tedavi (aranan çare) | cure ✔ | SINIR-7'nin kendisi "treatment"; "Gelişmiş Tedavi" → "Advanced Treatment". |
| ters (tedavi/prototip) | reverse / reversal | |
| tedavi prototipi | cure prototype ✔ (prototip → prototype) | |
| sürü | horde ✔ | "büyük sürü" → "great/big horde". |
| iri olan(lar) | the big one(s) | Brute'un halk ağzındaki adı. "İri Olan" → "The Big One". |
| tükürenler | spitters ✔ | |
| telsiz | radio ✔ | |
| yayın | broadcast ✔ | |
| verici | transmitter ✔ | |
| frekans | frequency | |
| hışırtı | static ✔ | Telsiz yayınlarındaki parazit. |
| anahtar kart | keycard ✔ | Kısa anışta "card". |
| jeneratör | generator ✔ | "yakıtla çalıştır" → "fuel (the generator)". |
| barikat | barricade ✔ | |
| enkaz | debris ✔ | |
| köprü | bridge ✔ | |
| karantina | quarantine ✔ | |
| laboratuvar | lab ✔ | |
| belge | document ✔ | |
| günlük (Atlas çalışanı) | diary ✔ | Askerî "GÜNLÜK" → "LOG"; "nöbet defteri" → "watch log"; "telsiz defteri" → "radio log". |
| eczacı / eczane | pharmacist ✔ / pharmacy | |
| muhtar | headman | |
| güvenlik şefi | security chief | |
| karar | decision ("Karar ver:" → "Decide:") | |
| seviye | level | "2. seviyeye güçlendir" → "Upgrade ... to level 2". |
| can (bina) | health | "tam cana getir" → "repair to full health". |
| etkisiz hâle getir | take down | |
| asker / işçi / mühendis | soldier / worker / engineer | |
| yiyecek, ilaç, metal, yakıt, mühimmat, odun | food, medicine, metal, fuel, ammo, wood | |
| moral | morale | B1. Kademeler: Düşük/Normal/Yüksek → Low/Normal/High. |
| enfekte / enfeksiyon | infected / infection | B1. "tedavi ediliyor" → "being treated" (hastanın tedavisi; aranan çare "cure"). |
| Topla / Burada tut / Bırak (emir) | Gather / Hold here / Release | KARARLAR 89, 96. "Topla" yığın istemiyle aynı anahtardır. |
| ekipman | equipment | B1. Birlikler sekmesinde: "Equipment found: 1/8". |
| gizli oda | secret room | B1/A4. |
| nüfus / nüfus sınırı | population / population limit | B1. |
| hava tahmini; açık, yağmurlu, sisli | forecast; clear, rainy, foggy | B1. |
| Karargâh | Headquarters / HQ | Bina adı "Headquarters"; dar satırda "HQ" ("Karargâh Sv.2" → "HQ Lv.2"). |
| Kışla | Barracks | |
| çanta | bag | A3. "depoya geçer" → "moves to storage". |

## Final adları
| TR | EN |
|---|---|
| Yeni Şafak | New Dawn |
| Kapalı Kapılar | Closed Gates |

## Biçim
- `%d`/`%s` yer tutucuları aynen kalır. Yüzde: "%30" → "30%" (yer tutucu değildir; bu metinler biçimlenmez).
- Belgelerde satır sonları (`\n`) korunur; belge dili kayıt/rapor dili (kısa, büyük harfli başlıklar).
- Diyaloglar konuşma dili, kısaltmalar serbest (it's, we'll).
