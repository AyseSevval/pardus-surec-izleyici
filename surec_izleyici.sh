#!/bin/bash
# Sistem kaynaklarını izleyen araç. Seçeneğe göre işi başlatır.
#Girdi noktası: Komut satırı seçeneğine bakar , uygun işleve yönlendirir.

SURUM="0.1"
# shellcheck source=lib/log.sh
source "$(dirname "$0")/lib/log.sh"
# shellcheck source=lib/ayar.sh
source "$(dirname "$0")/lib/ayar.sh"  #ana betiğe ayar dosyası bağlandı
# shellcheck source=lib/cekirdek.sh
source "$(dirname "$0")/lib/cekirdek.sh"   #ana betiğe bağlandı
# shellcheck source=lib/cron.sh
source "$(dirname "$0")/lib/cron.sh" # ana betiğe cron dosyası bağlandı
# shellcheck source=arayuz/tui.sh
source "$(dirname "$0")/arayuz/tui.sh"  # ana betiğe bağlandı
# shellcheck source=arayuz/gui.sh
source "$(dirname "$0")/arayuz/gui.sh" # ana betiğe bağlandı
# shellcheck source=lib/bagimlilik.sh
source "$(dirname "$0")/lib/bagimlilik.sh" # ana betiğe bağlandı
yardim_metni(){
   cat <<EOF
Pardus Süreç ve Kaynak İzleyici (sürüm $SURUM)
Çalıştırma biçimi: $0 SEÇENEK [ARGÜMAN]

 --gui                          Grafik arayüz(Zenity)
 --tui                          Terminal arayüz(whiptail)
 --liste                        En çok kaynak kullanan süreçleri listele
 --liste --bellek               Süreçleri bellek kullanımına göre sırala
 --ayar                         Geçerli ayarları göster
 --durdur PID                   Süreci durdur (dondur)
 --devam PID                    Durdurulan süreci devam ettir
 --oncelik PID DEĞER            Süreç önceliğini değiştir (-20 ile 19 arası)
 --olc                          Tek ölçüm al ve CSV dosyasına kaydet
 --izle [SANİYE]                Sürekli ölç ve değişimleri kontrol et (CTRL+C ile durdur)
 --kontrol                      Ölçümleri eşiklerle karşılaştır, aşılanı uyar
 --sonlandir PID                Seçilen süreci sonlandır (onay ister)
 --rapor                        Ölçüm kayıtlarından özet rapor üret 
 --cron-ekle [DAKİKA] [SAAT]    Düzenli ölçüm ve günlük rapor görevini crontab'a ekle
 --cron-kaldir                  Bu araca ait cron görevlerini kaldır
 --cron-goster                  Eklenmiş cron görevlerini göster
 --yardim                       Yardim metnini göster
EOF
}
ayar_yukle || exit 1   #ayarlar her çalışmada yükleniyor
bagimliliklari_kontrol "$1" || exit 1
case "$1" in
    --ayar)
        ayar_goster
        ;;
    --gui)
        log_yaz "GUI kipi açıldı"
        gui_menu || exit 1
        ;;
    --tui)
        log_yaz "TUI kipi açıldı"
        tui_menu || exit 1
        ;;
    --sonlandir)
        surec_sonlandir "$2" || exit 1 
        ;;
     --durdur)
        surec_durdur "$2" || exit 1
        ;;
    --devam)
        surec_devam_ettir "$2" || exit 1
        ;;
    --oncelik)
        surec_oncelik_degistir "$2" "$3" || exit 1
        ;;
    --liste)
        siralama="${2#--}"
        siralama="${siralama:-cpu}"
        log_yaz "Süreç listesi istendi (sıralama: $siralama)"
        surecleri_listele "$siralama" || exit 1
        ;;
    --olc)
        olcum_kaydet || exit 1
        ;;
    --izle)
        olcum_izle "$2" || exit 1
        ;;
    --kontrol)
        log_yaz "Eşik kontrolü istendi"
        esik_kontrol
        exit $?
        ;;
    --rapor)
        log_yaz "Rapor istendi"
        rapor_uret || exit 1
        ;;
    --cron-ekle)
        cron_ekle "$2" "$3" || exit 1
        ;;
    --cron-kaldir)
        cron_kaldir
        ;;
    --cron-goster)
        cron_goster
        ;;
    --yardim|-h|"")
        yardim_metni
        ;;
    *)
        hata_yaz "Geçersiz seçenek : $1"
        yardim_metni
        exit 1
        ;;
esac
