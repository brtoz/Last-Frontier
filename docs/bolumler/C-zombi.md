# C. Zombiler ve Dalgalar

**Dal:** `bolum/zombi` · **GDD:** 4.2, 4.3, 9, 18.1 (Zombiler, Savaş)

## Yapılacaklar
1. Ortak savaş parçaları (`scripts/combat/`): D'nin askerleri de kullanacak şekilde yeniden kullanılabilir bir saldırı bileşeni (menzil, hasar, bekleme süresi, hedefe `HealthComponent.of(t).take_damage()`), ve gerekirse basit bir hedef bulma yardımcısı. Bunları raporda açıkla.
2. Zombi temel sahnesi ve durum makinesi (`scripts/ai/zombies/`, `scenes/enemies/`): `CharacterBody2D`, katman 4 (enemies), maske 1 (world) + 5 (buildings). `zombies` grubu, `HealthComponent`. Durumlar en az: Idle, Walk (yerleşime doğru), Attack (yoldaki duvar, menzildeki birlik veya oyuncu), Dead. Hedef önceliği: önündeki bina > menzildeki birlik/oyuncu > yerleşim merkezi (x = 0).
3. Türler (`data/zombies/`): **Walker** (yavaş, düşük saldırı hızı) ve **Runner** (hızlı, düşük can). Değerler veri dosyasında, tahmin.
4. `WaveManager` (`scenes/systems/wave_manager.tscn`, `Systems` altına): `night_started` gelince dalga başlatır; zombi sayısı ve Runner oranı gün sayısıyla artar (yalnız can artırma yok, GDD 4.3). Her iki `ZombieSpawn` noktasından, zamana yayılmış olarak doğurur. `wave_started`, ölen her zombide `zombie_died`, hepsi ölünce `wave_cleared` yayar.
5. Gün doğduğunda kalan zombilere ne olacağına basit bir karar ver (öneri: doğdukları kenara çekilip kaybolsunlar), uygula ve raporda "tasarım kararı, onay bekliyor" diye belirt.
6. D'nin askerleri henüz yok: test için hata ayıklama amaçlı basit bir "hedef kukla" veya test içinde doğrudan hasar ver. Test haritasına kalıcı hile koyma.
7. `tests/test_zombi.gd`: dalga boyutunun güne göre artması, zombinin duvara saldırması, ölünce sinyal ve silinme, `wave_cleared`.

## Kapsam dışı
Brute, Spitter, özel zombiler (MVP sonrası). Asker yapay zekâsı (D).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
