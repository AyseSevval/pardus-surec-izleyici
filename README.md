# Pardus Süreç ve Kaynak İzleyici

BLM0365 Linux Araçları ve Kabuk Programlama, 2026-2027 Güz dönemi projesi (Konu 3.5: Süreç ve Kaynak İzleyici).

Hazırlayan: Ayşe Şevval Çokaslan, 23360859055

## Tanıtım

Bu proje Pardus işletim sistemi üzerinde çalışan ve tamamen BASH kullanılarak geliştirilmiş bir süreç ve kaynak izleme aracıdır.
Program ile sistemde çalışan süreçler görüntülenebilir ve yönetilebilir. Ayrıca CPU, bellek ve disk kullanımı takip edilerek belirlemiş olduğum eşik değeri aşıldığında kullanıcıya uyarı verilir.
Yapılan ölçümler .csv dsyasına kaydedilir ve bu ölçüm kayıtları kullanılarak rapor oluşturulabilir.
Program üç farklı kip üzerinde çalışabilir:

- **GUI:** Zenity ile grafik arayüz (`--gui`)
- **TUI:** whiptail ile terminal menüsü (`--tui`)
- **CLI:** Pencere açmadan komut satırı seçenekleri, cron ile zamanlanabilir

Bu üç kullanım şeklinde de aynı `lib/` klasöründeki fonksiyonlar kullanılarak kod tekrarı önlenmiştir. 

## Özellikler
- Sistemde çalışan süreçleri CPU ve bellek kullanımına göre listeleme
- CPU, bellek ve disk kullanımını takip etme 
- Süreci sonlandırma (onay ister), durdurma, devam ettirme, önceliğini değiştirme
- Belirlenen eşik değeri aşıldığında uyarı verme
- Ölçümleri CSV dosyasına kaydetme, sistemi belirli aralıklarla izleme 
- Kayıtlardan ortalama ve en yüksek değerleri içeren rapor üretme
- Ölçüm ve günlük rapor görevlerini crontab'a ekleme ve kaldırma
- Tüm işlemleri ve hataları tarihli log dosyalarına yazma
- Eksik paket(bağımlılık), hatalı giriş veya yetki sorunu olduğunda kullanıcıya anlaşılır hata mesajları gösterme

## Gereksinimler

Test ortamı: **Pardus 25.2 XFCE** (VirtualBox sanal makinesi).

| Paket | Ne için kullanılıyor |
|---|---|
| `bash` | Betiğin kendisi |
| `procps` | `ps`, `top`, `free` |
| `bc` | Ondalıklı eşik karşılaştırması |
| `cron` | Zamanlanmış görevler (`crontab`) |
| `zenity` | GUI kipi |
| `whiptail` | TUI kipi |
| `shellcheck` | Geliştirme sırasında betik denetimi (isteğe bağlı) |

## Kurulum

```bash
sudo apt update
sudo apt install git zenity whiptail bc procps cron
git clone https://github.com/AyseSevval/pardus-surec-izleyici.git
cd pardus-surec-izleyici
chmod +x surec_izleyici.sh
./surec_izleyici.sh --yardim
```

Eksik bir paket olursa araç hangi paketi kurmanız gerektiğini söyler.

## Ayarlar

Eşikler ve yollar `ayar.conf` dosyasından okunur. Aynı değişkenler ortam değişkeniyle de ezilebilir:

```bash
CPU_ESIGI=50 ./surec_izleyici.sh --kontrol
```

| Değişken | Varsayılan | Anlamı |
|---|---|---|
| `CPU_ESIGI` | 80 | CPU kullanımı uyarı eşiği (%) |
| `BELLEK_ESIGI` | 85 | Bellek kullanımı uyarı eşiği (%) |
| `DISK_ESIGI` | 90 | Disk kullanımı uyarı eşiği (%) |
| `LISTE_SAYISI` | 10 | Süreç listesinde gösterilen satır sayısı |
| `IZLEME_ARALIGI` | 5 | `--izle` ölçüm aralığı (saniye) |
| `OLCUM_DOSYASI` | `olcumler/olcumler.csv` | Ölçümlerin kaydedildiği dosya |
| `RAPOR_DIZINI` | `raporlar/` | Raporların yazıldığı klasör |

## Proje yapısı

```
pardus-surec-izleyici/
├── surec_izleyici.sh    Ana betik: seçenekleri ayrıştırır
├── ayar.conf            Eşikler ve dosya yolları
├── lib/
│   ├── log.sh           Log yazma fonksiyonları
│   ├── ayar.sh          Ayar dosyasını yükleme
│   ├── bagimlilik.sh    Eksik paket kontrolü
│   ├── cekirdek.sh      Süreç, ölçüm, eşik ve rapor fonksiyonları
│   └── cron.sh          Crontab ekleme ve kaldırma
├── arayuz/
│   ├── tui.sh           whiptail menüsü
│   └── gui.sh           Zenity arayüzü
├── ekran/               README ekran görüntüleri
├── logs/                Çalışma ve hata logları
├── olcumler/            CSV ölçüm kayıtları
└── raporlar/            Üretilen raporlar
```
### CLI seçenekleri

| Seçenek | Açıklama |
|---|---|
| `--gui` | Grafik arayüzü (Zenity) açar |
| `--tui` | Terminal menüsünü (whiptail) açar |
| `--liste` | En çok CPU kullanan süreçleri listeler |
| `--liste --bellek` | Süreçleri bellek kullanımına göre sıralar |
| `--sonlandir PID` | Süreci sonlandırır (onay ister) |
| `--durdur PID` | Süreci durdurur (dondurur) |
| `--devam PID` | Durdurulan süreci devam ettirir |
| `--oncelik PID DEĞER` | Süreç önceliğini değiştirir (-20 ile 19) |
| `--olc` | CPU, bellek ve disk ölçümü alıp CSV dosyasına kaydeder |
| `--izle [SANİYE]` | Sürekli ölçer ve eşikleri kontrol eder (Ctrl+C ile durur) |
| `--kontrol` | Ölçümleri eşiklerle karşılaştırır, aşılanı uyarır |
| `--rapor` | Ölçüm kayıtlarından özet rapor üretir |
| `--ayar` | Geçerli ayarları gösterir |
| `--cron-ekle [DAKİKA] [SAAT]` | Ölçüm ve günlük rapor görevini crontab'a ekler |
| `--cron-kaldir` | Bu araca ait cron görevlerini kaldırır |
| `--cron-goster` | Eklenmiş cron görevlerini gösterir |
