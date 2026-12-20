# B2. Ses Kayıtları: Seslendirme Listesi

Seslendirmeyi koordinatör ElevenLabs ile Türkçe ve İngilizce üretir (KARARLAR 62; önce örnekler kullanıcı onayına).

## Teknik
- Dosya adları sabit: `assets/story/recordings/<kimlik>_tr.ogg` ve `<kimlik>_en.ogg` (Ogg Vorbis, mono, 44.1 kHz önerilir).
- Dosya yoksa oyun yalnız altyazı gösterir (okuma süresince); dosya eklenince başka bir değişiklik gerekmez. Altyazı satırları ses süresine metin uzunluğuyla orantılı bölünür.
- Ortam sesi (cızırtı, rüzgâr, yankı) seslendirmenin içinde olabilir; ayrı katman gerekmez. Hedef süre ±%30 esnektir.
- Satırlar arasında kısa (0,5–1 sn) duraklar bırakın; teyp kayıtlarının başında ve sonunda kısa teyp tıkırtısı uygundur.
- Özel adlar İngilizcede de aynen okunur: Son Sınır, SINIR-7, Denek 0, Ece, Kemal, Leyla, Selim, Erdem, Atlas.

## Konuşanlar
| Konuşan (TR / EN) | Kayıtlar |
|---|---|
| Sığınak telsizcisi / Refuge radio operator | `son_sinir_yayini` |
| Muhtar / Headman | `muhtar_teybi` |
| Atlas çalışanı / Atlas employee | `atlas_calisani_teybi` |
| Nöbetçi / Sentry | `geri_cekilme_emri` |
| Yzb. Erdem / Capt. Erdem | `geri_cekilme_emri` |
| Dr. Leyla Kaya / Dr. Leyla Kaya | `leyla_ses_notu` |
| Selim / Selim | `selim_telsizi` |
| Atlas araştırmacısı / Atlas researcher | `denek0_kaydi` |
| Genç asker / Young soldier | `son_nobetci` |
| Yaşlı bilim insanı / Old scientist | `siginak_kurucusu` |

## Kayıtlar

### 1. `son_sinir_yayini`: Son Sınır yayını (tam kayıt) / Son Sınır broadcast (full recording)

- **Tür:** telsiz · **Hedef süre:** 18 sn · **Nerede:** Bir anla gelir: `bolum1_tamam` bayrağı
- **Dosyalar:** `son_sinir_yayini_tr.ogg`, `son_sinir_yayini_en.ogg`
- **Ses tarifi (TR):** Orta yaşlı kadın (45-50), sakin ama çok yorgun, ezberlenmiş anons tonu. Yoğun telsiz cızırtısı, ara ara sinyal kesilmesi.
- **Voice (EN):** Middle-aged woman (45-50), calm but exhausted, a memorised announcement tone. Heavy radio static, the signal drops now and then.

| Konuşan | TR | EN |
|---|---|---|
| Sığınak telsizcisi / Refuge radio operator | Burası Son Sığınak. Bu yayın her gece saat 03.10'da tekrarlanır. | This is the Last Refuge. This broadcast repeats every night at 03:10. |
| Sığınak telsizcisi / Refuge radio operator | Son Sınır hattı doğuda hâlâ açık. Hayatta kalanlar doğuya, sığınağa gelsin. | The Son Sınır line is still open in the east. Survivors, head east, to the refuge. |
| Sığınak telsizcisi / Refuge radio operator | Isırılanları getirmeyin. Tekrar ediyorum: ısırılanları getirmeyin. | Do not bring the bitten. I repeat: do not bring the bitten. |

### 2. `muhtar_teybi`: Muhtarın teybi / The headman's tape

- **Tür:** teyp · **Hedef süre:** 22 sn · **Nerede:** Haritada teyp: kasaba bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `muhtar_teybi_tr.ogg`, `muhtar_teybi_en.ogg`
- **Ses tarifi (TR):** Yaşlı adam (65-70), kalın ve titrek ses, köy hoparlöründen anons yapar gibi; ikinci bölümde yorgun ve alçak. Eski teyp hışırtısı, uzakta köpek havlaması.
- **Voice (EN):** Old man (65-70), deep and shaky voice, like a village loudspeaker announcement; tired and low in the second part. Old tape hiss, a dog barking far away.

| Konuşan | TR | EN |
|---|---|---|
| Muhtar / Headman | Kasaba halkının dikkatine! Askerler yarın sabah otobüs gönderecek. | Attention, people of the town! The soldiers will send buses tomorrow morning. |
| Muhtar / Headman | Herkes tek çanta alsın. Hayvanları bağlamayın, salın gitsinler. | Everyone take one bag. Don't tie up the animals, let them go. |
| Muhtar / Headman | ...Otobüs gelmedi. Üçüncü gün. Bu teybi okulun bodrumuna bırakıyorum. Kim bulursa: köprüye gitmeyin. | ...The bus never came. Third day. I'm leaving this tape in the school basement. Whoever finds it: don't go to the bridge. |

### 3. `atlas_calisani_teybi`: Ormandaki teyp / The tape in the forest

- **Tür:** teyp · **Hedef süre:** 20 sn · **Nerede:** Haritada teyp: orman bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `atlas_calisani_teybi_tr.ogg`, `atlas_calisani_teybi_en.ogg`
- **Ses tarifi (TR):** Genç adam (30'lar), nefes nefese, fısıltıyla konuşuyor, korkmuş ama kararlı. Açık hava: rüzgâr, kuru yaprak hışırtısı, uzakta karga.
- **Voice (EN):** Young man (30s), out of breath, whispering, scared but determined. Outdoors: wind, rustling dry leaves, a crow in the distance.

| Konuşan | TR | EN |
|---|---|---|
| Atlas çalışanı / Atlas employee | Adım önemli değil. Atlas'ta laboratuvar teknisyeniydim. | My name doesn't matter. I was a lab technician at Atlas. |
| Atlas çalışanı / Atlas employee | Kayıtları yanıma aldım ama ormanda kayboldum. Günlüğümü parça parça bırakıyorum. | I took the records with me, but I got lost in the forest. I'm leaving my diary behind piece by piece. |
| Atlas çalışanı / Atlas employee | Bulursan... hepsini birleştir. Ne yaptığımızı herkes bilmeli. | If you find them... put them all together. Everyone should know what we did. |

### 4. `geri_cekilme_emri`: Geri çekilme telsizi / The retreat radio call

- **Tür:** telsiz · **Hedef süre:** 18 sn · **Nerede:** Bir anla gelir: `askeri_kayitlari` bayrağı
- **Dosyalar:** `geri_cekilme_emri_tr.ogg`, `geri_cekilme_emri_en.ogg`
- **Ses tarifi (TR):** Erdem: erkek (40'lar), sert, askerî, kısa cümleler, duygusunu bastırıyor. Nöbetçi: genç erkek (20'ler), panik içinde. Telsiz cızırtısı, arkada kamyon motoru ve bağırışlar.
- **Voice (EN):** Erdem: man (40s), hard, military, short sentences, holding his feelings down. Sentry: young man (20s), panicking. Radio static, truck engines and shouting behind.

| Konuşan | TR | EN |
|---|---|---|
| Nöbetçi / Sentry | Komutanım, köprüde sivil var. Kadınlar, çocuklar... Ne yapalım? | Sir, there are civilians on the bridge. Women, children... What do we do? |
| Yzb. Erdem / Capt. Erdem | Emir açık. Hat kapanıyor. Köprüyü uçurun. | The order is clear. The line is closing. Blow the bridge. |
| Nöbetçi / Sentry | Ama komutanım... | But sir... |
| Yzb. Erdem / Capt. Erdem | Uçurun dedim. Son Sınır'ın öbür yanına kimse geçmeyecek. | I said blow it. No one crosses to the other side of Son Sınır. |

### 5. `leyla_ses_notu`: Dr. Kaya'nın ses notu / Dr. Kaya's voice note

- **Tür:** teyp · **Hedef süre:** 22 sn · **Nerede:** Haritada teyp: hastane bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `leyla_ses_notu_tr.ogg`, `leyla_ses_notu_en.ogg`
- **Ses tarifi (TR):** Kadın (35-40), bilim insanı; hızlı, kontrollü, klinik ama altında korku seziliyor. Boş hastane koridoru yankısı, uzakta kesik kesik alarm.
- **Voice (EN):** Woman (35-40), a scientist; fast, controlled, clinical, with fear underneath. Echo of an empty hospital corridor, a broken alarm in the distance.

| Konuşan | TR | EN |
|---|---|---|
| Dr. Leyla Kaya | Ses notu, on ikinci gün. Hasta 14'ün yarası dört saatte kapandı. Ateşi düşmüyor. | Voice note, day twelve. Patient 14's wound closed in four hours. The fever isn't coming down. |
| Dr. Leyla Kaya | SINIR-7 hücreleri durmuyor. Doku yenileniyor, yenileniyor... ve beyni de yeniden yazıyor. | The SINIR-7 cells don't stop. The tissue renews, and renews... and it rewrites the brain too. |
| Dr. Leyla Kaya | Bunu tersine çevirebilirim. Bana yalnızca zaman ve tesisin kayıtları lazım. | I can reverse this. All I need is time and the facility's records. |

### 6. `selim_telsizi`: Selim'in kamp telsizi / Selim's camp radio

- **Tür:** telsiz · **Hedef süre:** 18 sn · **Nerede:** Bir anla gelir: `selim_tanisildi` bayrağı
- **Dosyalar:** `selim_telsizi_tr.ogg`, `selim_telsizi_en.ogg`
- **Ses tarifi (TR):** Erkek (50'ler), kalın, otoriter ama sıcak, kalabalığa güven veren bir lider. El telsizi, fabrika yankısı, arkada kalabalık uğultusu.
- **Voice (EN):** Man (50s), deep, authoritative but warm, a leader who reassures a crowd. Handheld radio, factory echo, the murmur of a crowd behind.

| Konuşan | TR | EN |
|---|---|---|
| Selim | Fabrika kampına: bu gece nöbet iki katı. Kimse duvardan inmesin. | To the factory camp: double watch tonight. Nobody comes down off the wall. |
| Selim | Yabancılar geldi. Silahları var ama gözleri aç değil. Konuşacağım. | Strangers have arrived. They have guns, but they don't look hungry. I'll talk to them. |
| Selim | Kart bende kalacak. Ne olursa olsun, iki yüz kişiyi kapının ardında bırakmam. | The card stays with me. Whatever happens, I won't leave two hundred people behind the gate. |

### 7. `denek0_kaydi`: Laboratuvar kaydı: Denek 0 / Lab recording: Denek 0

- **Tür:** teyp · **Hedef süre:** 22 sn · **Nerede:** Haritada teyp: yeralti bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `denek0_kaydi_tr.ogg`, `denek0_kaydi_en.ogg`
- **Ses tarifi (TR):** Erkek (50'ler), soğuk ve klinik, kayıt cihazına dikte ediyor; son satırda paniğe kapılıyor ve kayıt kesiliyor. Havalandırma uğultusu, metal oda yankısı.
- **Voice (EN):** Man (50s), cold and clinical, dictating into a recorder; panics in the last line and the recording cuts off. Ventilation hum, metal room echo.

| Konuşan | TR | EN |
|---|---|---|
| Atlas araştırmacısı / Atlas researcher | Deney 31. Denek 0: tesis güvenlik görevlisi, gönüllü. Doz: tam. | Trial 31. Denek 0: facility security guard, volunteer. Dose: full. |
| Atlas araştırmacısı / Atlas researcher | Saat 02.00. Kesik tamamen kapandı. Denek sakin. Nabız dakikada otuz. | 02:00. The cut has fully closed. The subject is calm. Pulse thirty per minute. |
| Atlas araştırmacısı / Atlas researcher | Saat 03.40. Denek kayışları... Hayır. Kapıyı kapatın! Kapıyı... | 03:40. The subject's straps... No. Close the door! The door... |

### 8. `son_nobetci`: Son nöbetçinin telsizi / The last sentry's radio

- **Tür:** telsiz · **Hedef süre:** 18 sn · **Nerede:** Haritada teyp: sehir bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `son_nobetci_tr.ogg`, `son_nobetci_en.ogg`
- **Ses tarifi (TR):** Genç erkek (20'ler), korkmuş, alçak sesle konuşuyor, sonunda sakin bir teslimiyet. Telsiz cızırtısı, yağmur, uzakta inleyen sürü.
- **Voice (EN):** Young man (20s), frightened, speaking low, calm resignation at the end. Radio static, rain, a horde moaning in the distance.

| Konuşan | TR | EN |
|---|---|---|
| Genç asker / Young soldier | Hat Komutanlığı, burası Şehir Merkezi, Nokta 4. Kimse cevap vermiyor. | Line Command, this is City Center, Post 4. Nobody is answering. |
| Genç asker / Young soldier | Erzak bitti. Erdem "tedavi gelecek" dedi. Kimse gelmedi. | The supplies are gone. Erdem said "the cure is coming." Nobody came. |
| Genç asker / Young soldier | Kapıyı açıp eve gidiyorum. Sürü uyuyor olsun diye dua edin. | I'm opening the gate and going home. Pray the horde is asleep. |

### 9. `siginak_kurucusu`: Sığınağın ilk kaydı / The refuge's first recording

- **Tür:** teyp · **Hedef süre:** 22 sn · **Nerede:** Haritada teyp: siginak bölgesi (StoryMarkers/TapeSpot1)
- **Dosyalar:** `siginak_kurucusu_tr.ogg`, `siginak_kurucusu_en.ogg`
- **Ses tarifi (TR):** Yaşlı adam (70), yumuşak, ağır, pişmanlık dolu. Küçük kapalı oda, teyp motorunun tıkırtısı, arkada telsiz vericisinin düşük uğultusu.
- **Voice (EN):** Old man (70), soft, slow, full of regret. Small closed room, the click of the tape motor, the low hum of a radio transmitter behind.

| Konuşan | TR | EN |
|---|---|---|
| Yaşlı bilim insanı / Old scientist | Atlas'tan altı kişi kaçtık. Şimdi dört kişiyiz. | Six of us escaped Atlas. Now there are four. |
| Yaşlı bilim insanı / Old scientist | SINIR-7'yi biz yaptık. Tersini de biz bulmalıyız. Hastanede kalan Leyla'dan haber yok. | We made SINIR-7. We must find its reversal too. No word from Leyla, who stayed at the hospital. |
| Yaşlı bilim insanı / Old scientist | Yayını her gece kendim açıyorum. Biri duyarsa... belki affediliriz. | I start the broadcast myself every night. If someone hears it... maybe we will be forgiven. |

## Üretim (sürüm 1.1.0)

Dokuz kaydın Türkçe ve İngilizce seslendirmesi ElevenLabs ile üretildi ve `assets/story/recordings/` altına konuldu (18 dosya, Ogg Vorbis, mono, 44,1 kHz, −18 LUFS). Her konuşmacı iki dilde aynı sesle okundu.

| Konuşan | Ses |
|---|---|
| Sığınak telsizcisi | Perihan |
| Muhtar | Dede Hasan |
| Atlas çalışanı | Neco |
| Nöbetçi | Alp |
| Yzb. Erdem | Hakan |
| Dr. Leyla Kaya | Elara |
| Selim | Yavuz Türkmen |
| Atlas araştırmacısı | Mehmet Arpali |
| Genç asker | Emirhan |
| Yaşlı bilim insanı | Yusuf Gevrek |

- Telsiz kayıtlarına dar bant, sıkıştırma ve cızırtı; teyp kayıtlarına hafif dalgalanma ve hışırtı eklendi. Leyla'nın notunda koridor yankısı var.
- `geri_cekilme_emri` iki konuşmacılıdır: dört satır ayrı üretildi ve yarım saniye arayla birleştirildi.
- Tarifteki arka plan sesleri (köpek, karga, kamyon, yağmur, kalabalık) eklenmedi; yalnızca cızırtı ve hışırtı var.
- Süreler hedefin altında kaldı (13–22 sn; hedef 18–22 sn, ±%30 içinde).
