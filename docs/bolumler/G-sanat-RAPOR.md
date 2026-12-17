# G. Art Bible: Rapor

Dal: `bolum/sanat`. Yalnızca sahip olunan yollara yazıldı; kod değişmedi.

## Ne yapıldı
- `docs/ART-BIBLE.md`: GDD 13.5'teki tüm standartlar somut değerlerle (pixel ölçeği, karakter boyutları, palet, kontur/ışık/gölge, animasyon kare+FPS, sprite sheet ve pivot, zemin/bina/çevre ölçekleri, parallax, mobil performans, yer tutucu/final ayrımı).
- `assets/palette/`: 48 renkli ana palet: `palette.gpl`, `palette.hex`, `palette.png` (48x1), `palette.md`.
- `docs/pixelbolt/`: README, karakter, bina-çevre, arka plan/UI/efekt tarifleri ve `URETIM-KAYDI.md`.
- Referanslar (Until We Die, Kingdom Two Crowns) yalnızca ruh/yaklaşım olarak anlatıldı; hiçbir varlık kopyalanmadı veya taklit edilmedi.

## Nasıl test edildi
Belge işi. Paletin `.gpl/.hex/.png` dosyaları tek bir betikle üretildi (48 benzersiz renk doğrulandı). `tools/check.sh` ve `tools/test.sh` bu oturumda çalıştırılmadı: kod değişmediği için bozulma beklenmiyor, koordinatörün birleştirmede çalıştırması yeterli. Cihazda denenmedi.

## Kararlar (onay bekliyor)
1. Oyuncu gövdesi 32 px (kodun 16x32 yer tutucusuyla uyumlu); sprite karesi 48x48, çarpışma 16x32.
2. Kamera: zemin çizgisi y=0 ekranın ~%75'inde (y≈270).
3. Gün/gece tek sanat seti + `CanvasModulate` renk tonuyla (değerler Art Bible 3.2).
4. Atlas üst sınırı 1024x1024, toplam doku bütçesi 48 MB.
5. Brute 44 px (64x64 kare); Walker/Runner/Spitter 28-30 px.
6. Pixelbolt'un gerçek ayar adları bilinmediğinden tarifler genel adlarla yazıldı.

## Kodu etkileyen öneriler (çekirdek değişiklik isteği değil, ilgili bölümlere not)
- **Koordinatör/kamera**: y=0'ın ekranın ~%75'inde olması; kamera konumu tam sayıya yuvarlanması (pixel snap). `project.godot`'ta `2d/snap/snap_2d_transforms_to_pixel` ve `snap_2d_vertices_to_pixel` açılması önerilir.
- **Koordinatör/DayNight**: gece-gündüz için `CanvasModulate` ve Art Bible 3.2 renkleri; ışık kaynaklarının modulate dışında çizilmesi.
- **A/C/D**: Sprite düğümü `centered = true`, `offset = Vector2(0, -kare_yüksekliği/2)`; düğüm konumu ayak noktası. Tüm karakterler sağa bakar, sola `flip_h`. Karakter pozisyonları ve sprite'lar döndürülmez/kesirli ölçeklenmez.
- **A/C/D**: Animasyon adları: oyuncu `idle walk run interact injured death`; zombi `idle walk run attack hit death`; birlik `idle walk work attack defend injured death`. Vuruş karesi: Walker/Runner/Spitter 4., Brute 5. kare, asker attack 4. kare (hasarı animasyon karesine bağlamak isteniyorsa).
- **A/C/D**: Yer gölgesi sprite'a çizilmez; ortak bir gölge düğümü gerekir.
- **B**: İnşa noktası işareti 32x24; bina genişlikleri 16'nın katı; kapı 36 px; bina aşamaları `_stage1..3`, `_built`, `_ruin`.
- **E**: UI ve kritik öğeler kenardan ≥ 24 px içeride (safe area); ikon 16x16/24x24.
- **Mevcut yer tutucular**: boyutları Art Bible'a uydurulmalı (oyuncu 16x32, Walker 16x30, Runner 16x28, Brute 32x44). Renkler: palette.md'den.

## Bilinen eksikler
- Gerçek sprite üretilmedi (kapsam dışı). `URETIM-KAYDI.md` tüm satırlar `planlı`.
- Asker/doktor/mühendis ve diğer binaların ayrıntılı boyutları ilk sürümde bir kısmı aralık olarak verildi; üretime geçerken netleştirilir.
- Palet gerçek oyun ekran görüntüsüyle henüz denenmedi; ilk final sprite'larda küçük renk düzeltmeleri gerekebilir.

## Çekirdek değişiklik istekleri
Zorunlu yok. Yukarıdaki piksel snap ayarı (`project.godot`) ve `CanvasModulate` koordinatörün alanıdır, öneri olarak belirtildi.

## Diğer bölümlerin bilmesi gerekenler
Yeni sinyal, grup veya sahne eklenmedi. Yer tutucu renkler için `assets/palette/palette.md`. Varlık yolu ve adlandırma kuralı: `assets/<kategori>/<ad>_<animasyon>.png`; taslaklar `_placeholder/` altında.
