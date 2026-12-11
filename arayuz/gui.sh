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

gui_menu() {
    local secim
    local secenekler=(
        "1" "CPU'ya göre süreç listesi"
        "2" "Belleğe göre süreç listesi"
        "3" "Ayarları göster"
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
        esac
    done
}
