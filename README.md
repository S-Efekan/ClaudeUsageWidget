# Claude Usage Widget

Claude Code token kullanımını ve bunun API fiyatlarıyla karşılığını masaüstünde gösteren macOS widget'ı. Tasarımı Claude Code'un eski `/stats` ekranındaki ısı haritasından geliyor.

![Orta ve büyük boy widget, örnek verilerle](docs/preview.png)

*Görseldeki veriler örnektir.*

## Ne gösterir?

- **Orta boy:** son 4 ayın ısı haritası, toplam token, API karşılığı ve kaç gündür ara vermediğin (alev).
- **Büyük boy:** ek olarak en çok kullanılan model, oturum sayısı, en uzun oturum, seriler, aktif gün, yoğun saat ve bu ayın tutarı.

## Kurulum

macOS 14 veya üstü ve Xcode 16 veya üstü gerekir. Apple ID ya da geliştirici hesabı gerekmez.

```bash
git clone https://github.com/S-Efekan/ClaudeUsageWidget.git
cd ClaudeUsageWidget
./install.sh
```

Ardından masaüstüne sağ tıkla, **Widget'ları Düzenle**'yi seç ve **Claude Kullanımı**'nı ara.

`install.sh` uygulamayı `~/Applications` klasörüne kopyalar ve girişte açılması için bir LaunchAgent ekler. `./uninstall.sh` hepsini kaldırır. Yalnızca derlemek için `./build.sh` yeterli.

## Nasıl çalışır?

Widget'lar sandbox içinde çalıştığı için `~/.claude` klasörünü okuyamaz. Bu yüzden iki parça var:

- **Arka plan uygulaması** `~/.claude/projects` altındaki kayıtları 15 dakikada bir okur ve özeti `~/Library/Application Support/ClaudeUsageWidget` klasörüne yazar.
- **Widget** yalnızca bu özeti okur.

Veriler bilgisayardan çıkmaz; uygulama ağa hiç bağlanmaz.

## Notlar

- Tutar, kullanımın API liste fiyatlarıyla karşılığıdır; abonelikte ödediğin tutar değildir.
- Fiyatlar `Sources/Shared/Pricing.swift` içinde sabittir (19 Aralık 2026). Listede olmayan modeller $0 sayılır.
- Claude Code eski kayıtları sildiyse o günler boş görünür.

Bu proje resmî değildir; Anthropic ile bağlantısı yoktur.
