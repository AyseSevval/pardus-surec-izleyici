#!/bin/bash
# Zenity ile grafik arayüz. İşi lib/ fonksiyonları yapar, burası sadece sorar ve gösterir.

gui_bagimlilik_kontrol() {
    if ! command -v zenity > /dev/null; then
        hata_yaz "zenity bulunamadı (sudo apt install zenity)"
        return 1
    fi
    if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
        hata_yaz "Grafik oturumu bulunamadı, GUI için masaüstü terminalinden çalıştırın"
        return 1
    fi
}

# Metni kaydırılabilir pencerede gösterir.
gui_metin_goster() {
    printf '%s\n' "$2" | zenity --text-info --title="$1" --width=760 --height=480 2> /dev/null
}

# Verilen komutu çalıştırır, çıktısını ve hata mesajlarını pencerede gösterir.
gui_calistir() {
    local baslik="$1" cikti
    shift
    cikti="$("$@" 2>&1)"
    gui_metin_goster "$baslik" "${cikti:-İşlem tamamlandı.}"
}
# Kullanıcıdan metin alır, iptal edilirse 1 döner.
gui_sor() {
    zenity --entry --title="Pardus Süreç İzleyici" --text="$1" --entry-text="${2:-}" 2> /dev/null
}

# PID sorar ve doğrular. Geçersizse hata penceresi gösterir, geçerliyse PID'i yazdırır.
gui_pid_sor() {
    local pid cikti
    pid="$(gui_sor "$1")" || return 1
    if ! cikti="$(pid_dogrula "$pid" 2>&1)"; then
        zenity --error --title="Hata" --text="$cikti" 2> /dev/null
        return 1
    fi
    printf '%s\n' "$pid" # Geçerli PID'i üst fonksiyona föndürmek için ekrana yazdır.
}

gui_surec_sonlandir() {
    local pid ad # Geçerli bir PID al, hata olursa menüye döner
    pid="$(gui_pid_sor "Sonlandırılacak sürecin PID numarası:")" || return 0
    ad="$(ps -p "$pid" -o comm=)" # p -o comn sürecin adını alır. Başlık satırını gizler.
    if zenity --question --title="Onay" --text="PID $pid ($ad) sonlandırılsın mı?" 2> /dev/null; then
        # GUI'de zaten onay alındığı için  ONAY_GEREKLİ=hayır ile ikinci kez sorulmaz
        ONAY_GEREKLI=hayir gui_calistir "Süreç sonlandır" surec_sonlandir "$pid"
    fi
}

# Durdurma ve devam ettirme aynı akışı kullanır, sadece çağrılan lib fonksiyonu değişir.
gui_surec_sinyal() {
    local baslik="$1" soru="$2" islem="$3" pid 
    pid="$(gui_pid_sor "$soru")" || return 0 # Kullanıcıdan doğrulanmış PID al 
    gui_calistir "$baslik" "$islem" "$pid"
}

gui_oncelik() {
    local pid deger
    pid="$(gui_pid_sor "Önceliği değiştirilecek PID:")" || return 0
    deger="$(zenity --scale --title="Öncelik" --text="Yeni nice değeri (büyük sayı = düşük öncelik):" \
        --min-value=-20 --max-value=19 --value=10 2> /dev/null)" || return 0
    gui_calistir "Öncelik" surec_oncelik_degistir "$pid" "$deger"
}
gui_menu() {
    local secim
    local secenekler=(
        "1" "CPU'ya göre süreç listesi"
        "2" "Belleğe göre süreç listesi"
        "3" "Ayarları göster"
        "4" "Süreci sonlandır"
        "5" "Süreci durdur"
        "6" "Süreci devam ettir"
        "7" "Süreç önceliğini değiştir"
    )

    gui_bagimlilik_kontrol || return 1

    while true; do
        secim="$(zenity --list --title="Pardus Süreç İzleyici v$SURUM" \
            --text="Bir işlem seçin:" --column="No" --column="İşlem" \
            --hide-column=1 --print-column=1 --width=520 --height=480 \
            --cancel-label="Çıkış" "${secenekler[@]}" 2> /dev/null)" || break

        case "$secim" in
            1) gui_calistir "Süreçler (CPU)" surecleri_listele cpu ;;
            2) gui_calistir "Süreçler (Bellek)" surecleri_listele bellek ;;
            3) gui_calistir "Ayarlar" ayar_goster ;;
            4) gui_surec_sonlandir ;;
            5) gui_surec_sinyal "Süreç durdur" "Durdurulacak PID:" surec_durdur ;;
            6) gui_surec_sinyal "Süreç devam" "Devam ettirilecek PID:" surec_devam_ettir ;;
            7) gui_oncelik ;;
        esac
    done
}
