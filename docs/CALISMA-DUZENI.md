# Çalışma Düzeni

## Roller

- **Koordinatör oturum:** Kullanıcının konuştuğu tek oturum. GDD'yi bölümlere ayırır, ortak temeli kurar, diğer oturumlara görev verir, işlerini inceler ve `main`'e birleştirir.
- **Bölüm oturumları:** Her biri oyunun tek bir bölümünü geliştirir (örneğin oynanış, düşman yapay zekâsı, arayüz, bölüm tasarımı, ses, kayıt sistemi). Kullanıcıyla değil, koordinatörle iletişim kurar.

## Dallar

- `main`: Yalnızca incelenip onaylanmış iş.
- `bolum/<bolum-adi>`: Her bölüm oturumunun kendi dalı (örneğin `bolum/oynanis`).
- Bölüm oturumları `main`'e doğrudan yazmaz. Koordinatör inceler ve birleştirir.

## Akış

1. GDD `docs/gdd/` klasörüne eklenir.
2. Koordinatör bölüm planını ve model dağılımını hazırlar; kullanıcı onaylar.
3. Koordinatör ortak temeli (proje yapısı, kod kuralları, sistemler arası arayüzler) `main`'e kurar.
4. Her bölüm için `docs/bolumler/<bolum-adi>.md` görev tanımı yazılır ve bir oturum başlatılır.
5. Bölüm oturumu işini kendi dalına gönderir ve koordinatöre bildirir.
6. Koordinatör inceler, gerekirse düzeltme ister, sonra `main`'e birleştirir.

## Kurallar

- Birbirine bağlı bölümler sırayla, bağımsız olanlar paralel yürür.
- Aynı anda en fazla 2–3 bölüm oturumu açılır (kullanım sınırları için).
- Bir bölüm başka bir bölümün dosyalarını değiştirmez; ortak bir değişiklik gerekirse koordinatöre bildirir.
