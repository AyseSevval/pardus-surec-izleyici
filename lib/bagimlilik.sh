#!/bin/bash
# Gerekli komutların kurulu olup olmadığını denetler, eksikse kurulacak paketi söyler.

# Komut adından Pardus/Debian paket adına eşleme (ilişkisel dizi).
# declare -A bir ilişkisel dizidir(anahtar-değer). Komut adından paket adını bulur.
declare -A PAKET_ADI=(
    [ps]=procps [top]=procps [free]=procps
    [bc]=bc [awk]=gawk [zenity]=zenity
    [whiptail]=whiptail [crontab]=cron
)

# Parametre: çalışma kipi (--gui, --tui, --cron-ekle ...). Kipe göre gerekli komutlar değişir.
bagimliliklari_kontrol() {
    local kip="$1"
    local gerekli=(ps top free df awk sed grep bc)
    local eksik=() paketler=() komut

    case "$kip" in
        --yardim|-h|"") return 0 ;; # Hiçbir şey kontrol etmez. Bağımlılık eksikken bile yardım açılır.
        --gui) gerekli+=(zenity) ;;
        --tui) gerekli+=(whiptail) ;;
        --cron-*) gerekli+=(crontab) ;;
    esac

    for komut in "${gerekli[@]}"; do
        if ! command -v "$komut" > /dev/null; then
            eksik+=("$komut")
            paketler+=("${PAKET_ADI[$komut]:-$komut}") # ${PAKET_ADI[$komut]:-$komut} eşleme olmazsa komut adını da paket adı sayar. 

        fi
    done

    if (( ${#eksik[@]} > 0 )); then
        hata_yaz "Eksik komut: ${eksik[*]}. Kurmak için: sudo apt install ${paketler[*]}"
        return 1
    fi
}
