# tools/i18n: kaynak metin çıkarma (Y1)

Sözleşme: `docs/MIMARI.md` → Yerelleştirme. Anahtar (`msgid`) Türkçe kaynak metnin kendisidir.

## Çalıştırma
```sh
GODOT=~/.cache/godot/Godot_v4.4.1-stable_linux.x86_64   # tools/check.sh indirir
$GODOT --headless --path . --import                      # ilk sefer / yeni dosyadan sonra
$GODOT --headless --path . res://tools/i18n/extract.tscn                 # arayüz → tools/i18n/ui.pot, locale/en_ui.po ile karşılaştırır
$GODOT --headless --path . res://tools/i18n/extract.tscn -- --content    # içerik → tools/i18n/content.pot, locale/en_content.po
```
Seçenekler: `--pot <yol>` (çıktı), `--po <yol>` (karşılaştırılacak dosya), `--strict` (eksik anahtar varsa çıkış kodu 1).
Çıktıda `EKSİK:` (kaynakta var, `.po`'da yok ya da `msgstr` boş) ve `FAZLA:` (`.po`'da var, kaynakta artık yok) satırları listelenir.

## Neyi bulur
**Arayüz kipi (varsayılan)**
- `scripts/**.gd`: `tr("…")`, `UiStyle.tx("…")`, `UiStyle.label_t("…")`, `UiStyle.button_t("…")`, `UiStyle.set_key(x, "…")`.
- Sonu `# i18n` yorumuyla biten satırdaki bütün dizgeler (`&"…"` kimlikleri hariç). Sabit tablolar, `@export` varsayılanları ve
  anahtarı bir yardımcıya geçen satırlar için: `_menu_button("Devam", f)  # i18n`.
- `scenes/**.tscn` düğümlerinde: `prompt`, `verb`, `action_verb`, `locked_hint`, `locked_reason`, `label_text`, `tooltip_text`,
  `placeholder_text`; `text` yalnız Label/Button türlerinde.

**İçerik kipi (`--content`, Y2)**
- `data/**.tres` (ses hariç) yüklenerek: `display_name`, `title`, `description`, `text`, `unlock_hint`, `speaker`, `hint`,
  diyalog `lines` (konuşan + metin), `choices`, `EpilogueData`'nın bütün metinleri (varsayılan değerler dahil). Alt kaynaklara
  (görev hedefleri vb.) iner.
- `scenes/**.tscn`: düğümlerdeki `display_name`, `title`, `description`, `unlock_hint` ve gömülü veri kaynakları (belgeler).

## Kod yazarken
- Düğümde: `label.text = tr("Gün %d") % day`. Statik/düğüm dışı: `UiStyle.tx("…")` ya da `TranslationServer.translate("…")`.
- Sabit başlık/düğme: `UiStyle.label_t("Ayarlar")`, `UiStyle.button_t("Geri")`; dil değişince `UiStyle.retranslate(self)` yeniler.
- Kodla yazılan metni olan ekranlar `NOTIFICATION_TRANSLATION_CHANGED`'de kendini yeniler.
- Biçimli metin tek kalıp anahtar: `tr("%s: %s eksik") % [ad, maliyet]`; metni parça parça birleştirme.
- Veri metni (`.tres`) Türkçe kalır, ekrana basılırken `tr()` ile çevrilir.
