#!/bin/bash
# whiptail ile terminal arayüzü. İşi lib/ fonksiyonları yapar, burası sadece sorar ve gösterir.

tui_bagimlilik_kontrol() {
    if ! command -v whiptail > /dev/null; then
    # whiptail komutu bulunamazsa (çıktı /dev/null'a atılarak kontrol edilir) bloğa girer.
        hata_yaz "whiptail bulunamadı (sudo apt install whiptail)"
        return 1
    fi
}

# Uzun çıktıların okunabilmesi için --scrolltext parametresi kullanır.
tui_sonuc_goster() {
    whiptail --title "$1" --scrolltext --msgbox "$2" 22 78
    # $1 başlık, $2 gövde metni; pencere boyutu 22 satır x 78 sütundur.
}


tui_calistir() {

    local baslik="$1" cikti
    shift
    # $1 (başlık) argümanını atar; böylece $@ yalnızca çalıştırılacak komutu ve argümanlarını içerir.
    cikti="$("$@" 2>&1)"
    tui_sonuc_goster "$baslik" "${cikti:-İşlem tamamlandı.}"
}

tui_sor() {
# inputbox tek satırlık metin girdisi ister
    whiptail --inputbox "$1" 9 60 "${2:-}" 3>&1 1>&2 2>&3
    # $1 soru metni, 9x60 pencere boyutu, ${2:-} varsa varsayılan değer; whiptail çıktısını fd 3 üzerinden yakalar.
}


tui_surec_sonlandir() {
    local pid ad cikti
    pid="$(tui_sor "Sonlandırılacak sürecin PID numarası:")" || return 0
    cikti="$(pid_dogrula "$pid" 2>&1)" || { tui_sonuc_goster "Hata" "$cikti"; return 0; }
    ad="$(ps -p "$pid" -o comm=)"
    # -o comm : başlık olmadan dosya adı

    if whiptail --title "Onay" --yesno "PID $pid ($ad) sonlandırılsın mı?" 8 55; then
        ONAY_GEREKLI=hayir tui_calistir "Süreç sonlandır" surec_sonlandir "$pid"
        # surec_sonlandir'ın ikinci kez onay sormasını engellemek için ONAY_GEREKLI=hayir set edip çalıştırır.
    fi
}

tui_oncelik() {
# Bir sürecin nice öncelik değerini kullanıcıdan alıp güncelleyen fonksiyon.
    local pid deger
    pid="$(tui_sor "Önceliği değiştirilecek PID:")" || return 0
    deger="$(tui_sor "Yeni nice değeri (-20 ile 19):" "10")" || return 0
    # Yeni nice değerini varsayılan 10 ile sorar; iptal edilirse fonksiyondan çıkar.
    tui_calistir "Öncelik" surec_oncelik_degistir "$pid" "$deger"
}

tui_cron_ekle() {
# Ölçüm ve raporlama için zamanlanmış görev (cron) parametrelerini alan fonksiyon.
    local dakika saat
    dakika="$(tui_sor "Kaç dakikada bir ölçüm alınsın? (1-59)" "5")" || return 0
    # Dakika aralığını varsayılan 5 ile sorar; iptal edilirse çıkar.
    saat="$(tui_sor "Günlük rapor saat kaçta alınsın? (0-23)" "23")" || return 0
    # Rapor saatini varsayılan 23 ile sorar; iptal edilirse çıkar.
    tui_calistir "Cron" cron_ekle "$dakika" "$saat"
}

tui_menu() {
# Ana menüyü ekrana getirir ve seçilen fonksiyonu çağırır.
    local secim pid
    tui_bagimlilik_kontrol || return 1
    # whiptail kurulu mu ?

    while true; do
    # Kullanıcı menüden çıkana kadar
        secim="$(whiptail --title "Pardus Süreç İzleyici v$SURUM" --cancel-button "Çıkış" \
            --menu "Bir işlem seçin:" 22 72 12 \
            "1" "CPU'ya göre süreç listesi" \
            "2" "Belleğe göre süreç listesi" \
            "3" "Süreci sonlandır" \
            "4" "Süreci durdur" \
            "5" "Süreci devam ettir" \
            "6" "Süreç önceliğini değiştir" \
            "7" "Ölçüm al ve kaydet" \
            "8" "Eşik kontrolü" \
            "9" "Rapor üret" \
            "10" "Cron görevlerini ekle" \
            "11" "Cron görevlerini kaldır" \
            "12" "Ayarları göster" \
            3>&1 1>&2 2>&3)" || break
            # Menü seçimini alır; Çıkış veya ESC basılırsa while döngüsünü break ile sonlandırır.

        case "$secim" in
            1) tui_calistir "Süreçler (CPU)" surecleri_listele cpu ;;
            2) tui_calistir "Süreçler (Bellek)" surecleri_listele bellek ;;
            3) tui_surec_sonlandir ;;
            4) pid="$(tui_sor "Durdurulacak PID:")" && tui_calistir "Süreç durdur" surec_durdur "$pid" ;;
            5) pid="$(tui_sor "Devam ettirilecek PID:")" && tui_calistir "Süreç devam" surec_devam_ettir "$pid" ;;
            6) tui_oncelik ;;
            7) tui_calistir "Ölçüm" olcum_kaydet ;;
            8) tui_calistir "Eşik kontrolü" esik_kontrol ;;
            9) tui_calistir "Rapor" rapor_uret ;;
            10) tui_cron_ekle ;;
            11) tui_calistir "Cron" cron_kaldir ;;
            12) tui_calistir "Ayarlar" ayar_goster ;;
        esac
    done
}
