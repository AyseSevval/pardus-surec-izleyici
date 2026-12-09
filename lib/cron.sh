#!/bin/bash
# Cron işlemleri: ölçüm ve rapor görevlerini crontab'a ekler / kaldırır.
# Bu araca ait satırları bulabilmek için etiket kullanırız.
# Her satırın sonuna eklenir.
CRON_ETIKETI="# surec_izleyici"
BETIK_YOLU="$PROJE_DIZINI/surec_izleyici.sh"

# Cron görevlerini ekleyen fonksiyon.
# Parametreler: $1 = ölçüm aralığı (dakika), $2 = günlük rapor saati
cron_ekle() {
    # 1. parametre verilmediyse varsayılan 5 dakika olsun
    local dakika="${1:-5}"
    # 2. parametre verilmediyse rapor saati varsayılan 23:00 olsun
    local rapor_saati="${2:-23}"
    # Crontab komutu sistemde mi ?
    if ! command -v crontab > /dev/null; then
        hata_yaz "crontab bulunamadı (sudo apt install cron)"
        return 1
    fi

    # Dakika değeri sadece rakamlardan oluşmalı VE 1-59 aralığında olmalı
    if [[ ! "$dakika" =~ ^[0-9]+$ ]] || (( dakika < 1 || dakika > 59 )); then
        hata_yaz "Geçersiz dakika: '$dakika' (1-59 arası olmalı)"
        return 1
    fi
    # Saat değeri sadece rakamlardan oluşmalı VE 0-23 aralığında olmalı
    if [[ ! "$rapor_saati" =~ ^[0-9]+$ ]] || (( rapor_saati > 23 )); then
        hata_yaz "Geçersiz saat: '$rapor_saati' (0-23 arası olmalı)"
        return 1
    fi

    # Eski satırları temizleyip yenilerini ekler, böylece tekrar çalıştırınca çift satır oluşmaz.
    if {
        # Mevcut crontab'ı oku (hata varsa gizle, ör. henüz crontab yoksa)
        # ve etiketimizi taşıyan eski satırları çıkar, diğer kullanıcı görevlerine dokunma
        crontab -l 2> /dev/null | grep -v "$CRON_ETIKETI"
        # Her $dakika dakikada bir ölçüm yap; çıktı ve hataları cron.log'a ekle
        echo "*/$dakika * * * * $BETIK_YOLU --olc >> $LOG_DIZINI/cron.log 2>&1 $CRON_ETIKETI"
        # Her gün $rapor_saati:00'da rapor üret; çıktı ve hataları cron.log'a ekle
        echo "0 $rapor_saati * * * $BETIK_YOLU --rapor >> $LOG_DIZINI/cron.log 2>&1 $CRON_ETIKETI"
    } | crontab -; then

        log_yaz "Cron görevleri eklendi (her $dakika dakikada ölçüm, her gün $rapor_saati:00 rapor)"
        echo "Cron görevleri eklendi:"
        cron_goster
    else
        hata_yaz "Cron görevleri eklenemedi"
        return 1
    fi
}

cron_kaldir() {
    # Fonksiyona özel (yerel) değişken: kalan satırları tutacak
    local kalan

    # Mevcut crontab'tan etiketimizi taşımayan (yani başkalarına ait) satırları al
    kalan="$(crontab -l 2> /dev/null | grep -v "$CRON_ETIKETI")"
    if [[ -n "$kalan" ]]; then
        # Sadece onları crontab olarak geri yükle (bizim satırlar silinmiş olur)
        echo "$kalan" | crontab -
    else
        # Hiç görev kalmadıysa crontab'ı tamamen sil (hata çıktısını gizle)
        crontab -r 2> /dev/null
    fi

    log_yaz "Cron görevleri kaldırıldı"
    echo "Cron görevleri kaldırıldı."
}


# Bu araca ait cron satırlarını listeleyen fonksiyon.
cron_goster() {
    if ! crontab -l 2> /dev/null | grep "$CRON_ETIKETI"; then
        echo "Bu araca ait cron görevi yok."
    fi
}
