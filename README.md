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
## Tanıtım videosu

YouTube: https://www.youtube.com/watch?v=-tmYtM2dH9I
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
## Kullanım

Kip, ilk komut satırı parametresiyle seçilir. Parametresiz çalıştırınca yardım gösterilir.

```bash
./surec_izleyici.sh --yardim
```

### CLI seçenekleri

| Seçenek | Açıklama |
|---|---|
| `--gui` | Zenity ile grafik arayüzü açar |
| `--tui` | whiptail ile terminal menüsünü açar |
| `--liste` | En çok CPU kullanan süreçleri listeler |
| `--liste --bellek` | Süreçleri bellek kullanımına göre sıralar |
| `--sonlandir PID` | Seçilen süreci kullanıcıdan onay alarak sonlandırır |
| `--durdur PID` | Seçilen süreci geçici olarak durdurur|
| `--devam PID` | Durdurulan süreci devam ettirir |
| `--oncelik PID DEĞER` | Süreç önceliğini değiştirir (-20 ile 19) |
| `--olc` | CPU, bellek ve disk kullanımını ölçerek CSV dosyasına kaydeder |
| `--izle [SANİYE]` | Sistemi belirli aralıklarla izler, Ctrl+C ile durdurulabilir|
| `--kontrol` | Ölçümleri eşiklerle karşılaştırır, aşılanı uyarır |
| `--rapor` | Ölçüm kayıtlarından özet rapor üretir |
| `--ayar` | Geçerli ayarları gösterir |
| `--cron-ekle [DAKİKA] [SAAT]` | Ölçüm ve günlük rapor görevini crontab'a ekler |
| `--cron-kaldir` | Bu araca ait cron görevlerini kaldırır |
| `--cron-goster` | Eklenmiş cron görevlerini gösterir |

![CLI yardım ekranı](ekran/01-cli-yardim.png)

### Örnek senaryolar

**1. Fazla CPU kullanan süreci bulup yönetmek**

```bash
yes > /dev/null &                          # test için CPU yükü oluştur
./surec_izleyici.sh --liste                # yes en üstte görünür
./surec_izleyici.sh --oncelik 12345 10     # önceliğini düşür (PID'i listeden al)
./surec_izleyici.sh --sonlandir 12345      # onay sorar, e yazınca sonlandırır
```

![Süreç listesi](ekran/02-cli-liste.png)

**2. Süreci durdurup devam ettirmek**

```bash
sleep 1000 &
./surec_izleyici.sh --durdur 12346
ps -o pid,stat,comm -p 12346               # STAT sütunu T (durdurulmuş)
./surec_izleyici.sh --devam 12346
ps -o pid,stat,comm -p 12346               # STAT sütunu S (çalışıyor)
```

**3. Eşik uyarısı almak**

```bash
./surec_izleyici.sh --kontrol              # her şey normalse 0 ile çıkar
CPU_ESIGI=0 ./surec_izleyici.sh --kontrol  # eşiği düşürünce UYARI verir
echo $?                                    # eşik aşıldıysa çıkış kodu 2
```

Çıkış kodları: `0` her şey normal, `1` hata, `2` en az bir eşik aşıldı. Eşik değerlerini `ayar.conf` dosyasından kalıcı olarak değiştirebilirsiniz.

**4. Ölçüm almak, izlemek ve rapor üretmek**

```bash
./surec_izleyici.sh --olc                  # tek ölçüm alır, olcumler/olcumler.csv dosyasına ekler
./surec_izleyici.sh --izle 2               # 2 saniyede bir ölçer, Ctrl+C ile durur
./surec_izleyici.sh --rapor                # ortalama ve en yüksek değerleri hesaplar
```

Rapor ekrana yazılır ve `raporlar/` klasörüne tarihli bir `.txt` dosyası olarak kaydedilir.

![Rapor çıktısı](ekran/03-cli-rapor.png)

**5. Cron ile zamanlama**

```bash
./surec_izleyici.sh --cron-ekle 5 23       # her 5 dakikada ölçüm, her gün 23:00'te rapor
crontab -l                                 # eklenen iki satırı gösterir
./surec_izleyici.sh --cron-kaldir          # yalnızca bu araca ait satırları siler
```

Cron çıktıları `logs/cron.log` dosyasına yazılır. Kaldırma işlemi sizin diğer cron görevlerinize dokunmaz.

![Cron görevleri](ekran/04-cron.png)

**6. Hatalı kullanım ve yetki mesajları**

```bash
./surec_izleyici.sh --sonlandir abc        # Geçersiz PID (sadece rakam girilmeli)
./surec_izleyici.sh --sonlandir 999999     # PID ile çalışan bir süreç yok
./surec_izleyici.sh --sonlandir 1          # PID 1 korumalı
./surec_izleyici.sh --oncelik 12346 -5     # negatif öncelik için root gerekir (sudo ile çalıştırın)
```

Başka kullanıcıya (örneğin root) ait süreçlere işlem yapılmak istenirse araç bunu önceden bildirir. Gerekli bir paket eksikse hangi paketin kurulacağını söyler.
### TUI (whiptail)

```bash
./surec_izleyici.sh --tui
```

Menüde yukarı/aşağı ok ve **Enter** ile seçim yapılır, **Tab** ile düğmeler arasında geçilir, **Esc** veya **Çıkış** menüden çıkarır. Terminal penceresi en az 80x24 olmalıdır. Süreç sonlandırma, durdurma, devam ettirme, öncelik, ölçüm, eşik kontrolü, rapor ve cron işlemleri menüden yapılır.

![TUI ana menü](ekran/05-tui-menu.png)
![TUI süreç listesi](ekran/06-tui-liste.png)

### GUI (Zenity)

```bash
./surec_izleyici.sh --gui
```

Grafik oturumu (masaüstü terminali) gerekir. PID giriş penceresi, süreç sonlandırma onayı, öncelik için kaydırıcı ve eşik aşımında uyarı penceresi bulunur. Eşik uyarısını denemek için:

```bash
CPU_ESIGI=0 BELLEK_ESIGI=10 ./surec_izleyici.sh --gui    # menüden "Eşik kontrolü" seçilir
```

![GUI ana menü](ekran/07-gui-menu.png)
![GUI eşik uyarısı](ekran/08-gui-uyari.png)

### Log dosyaları

| Dosya | İçerik |
|---|---|
| `logs/surec_izleyici.log` | Yapılan işlemler, tarih ve saatle |
| `logs/hata.log` | Hatalar, tarih ve saatle |
| `logs/cron.log` | Cron ile çalışan görevlerin çıktısı |

```bash
tail -n 10 logs/surec_izleyici.log
```

Log, ölçüm ve rapor dosyaları `.gitignore` ile depo dışında tutulur.
## Zorunlu özellikler

Aşağıdaki tablo, ödevdeki zorunlu maddelerin kodda hangi dosyada ve hangi satırda karşılandığını gösterir.

| No | Özellik | Karşılandığı yer |
|---|---|---|
| 1 | Üç çalışma kipi | GUI: `surec_izleyici.sh` satır 50 (`--gui`), `arayuz/gui.sh` satır 91 (`gui_menu`). TUI: `surec_izleyici.sh` satır 54 (`--tui`), `arayuz/tui.sh` satır 67 (`tui_menu`). CLI: diğer tüm seçenekler `surec_izleyici.sh` satır 46'daki `case` bloğunda |
| 2 | Cron ile zamanlama | `lib/cron.sh` satır 10 (`cron_ekle`), satır 41 (`crontab -` ile ekleme), satır 52 (`cron_kaldir`), satır 60 (`crontab -` ile geri yazma), satır 72 (`cron_goster`) |
| 3 | Günlük (log) tutma | `>>` ile: `lib/log.sh` satır 9 (`log_yaz`), 12 (`hata_yaz`), 17 (`uyari_yaz`). `2>>` ile: `lib/cekirdek.sh` satır 66, 88, 118 |
| 4 | Fonksiyonlar | `lib/` ve `arayuz/` altında 40'tan fazla fonksiyon, örnek: `lib/cekirdek.sh` içinde 14, `arayuz/gui.sh` içinde 12 fonksiyon |
| 5 | Koşul ve döngüler | `case`: `surec_izleyici.sh` satır 46. `if`: `lib/cekirdek.sh` satır 29, 45. `for`: `lib/bagimlilik.sh` satır 25, `lib/cekirdek.sh` satır 167. `while`: `lib/cekirdek.sh` satır 230 |
| 6 | Dizi | `lib/cekirdek.sh` satır 155 (`adlar`, `esikler`, `olcumler`), `lib/bagimlilik.sh` satır 15 (`gerekli`) ve satır 6 (ilişkisel dizi `PAKET_ADI`), `arayuz/gui.sh` satır 93 (`secenekler`) |
| 7 | Pipe zinciri | `lib/cekirdek.sh` satır 20-23 (`ps \| head \| awk`), satır 129-132 (`top \| grep \| tail \| sed`) |
| 8 | Düzenli ifade | `=~`: `lib/cekirdek.sh` satır 29 (PID), 106 (öncelik), 220 (aralık). `sed`: satır 132. `awk`: satır 22, 138, 143 |
| 9 | Ayarlar | `ayar.conf` satır 5-7 (`CPU_ESIGI`, `BELLEK_ESIGI`, `DISK_ESIGI`, ortam değişkeniyle ezilebilir). `lib/ayar.sh` satır 7 (`ayar_yukle`), satır 13 (`source`) |
| 10 | Hata kontrolü | Eksik bağımlılık: `lib/bagimlilik.sh` satır 26, `lib/cekirdek.sh` satır 160, `lib/cron.sh` satır 16, `arayuz/gui.sh` satır 5, `arayuz/tui.sh` satır 5. Yetkisiz işlem: `lib/cekirdek.sh` satır 45, 111. Hatalı girdi: `lib/cekirdek.sh` satır 29, 106, 220. Çıkış kodu kontrolü: `lib/cekirdek.sh` satır 66, 88, 118 |

Satır numaraları son commit'teki koda göredir.
