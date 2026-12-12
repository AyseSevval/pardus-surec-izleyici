#!/bin/bash
# Süreç işlemleri: listeleme, durdurma, sonlandırma vb.
# Sistemde çalışan süreçleri azalan sıraya göre listeler. 
# LISTE_SAYISI değişkenine göre sınırlar ve awk ile hizalı bir tablo halinde ekrana yazar.
# Tüm süreçleri seçilen sütunlarla CPU'ya göre büyükten küçüğe sıralar.
# Local değişkenler sadece fonksiyonun içinde yaşar 
# ${1:-cpu}: fonksiyona argüman verilmezse cpu kullanılır.
surecleri_listele() {
    local siralama="${1:-cpu}"
    local alan

    case "$siralama" in
        cpu)    alan="-%cpu" ;;
        bellek) alan="-%mem" ;;
        *)
            hata_yaz "Geçersiz sıralama: $siralama (cpu veya bellek olmalı)"
            return 1
            ;;
    esac
    ps -eo pid,user:12,%cpu,%mem,comm --sort="$alan" \
        | head -n "$((LISTE_SAYISI + 1))" \
        | awk 'NR==1 {printf "%-8s %-12s %6s %7s  %s\n", "PID", "KULLANICI", "CPU%", "BELLEK%", "KOMUT"; next}
               {printf "%-8s %-12s %6s %7s  %s\n", $1, $2, $3, $4, $5}'
}
# PID'i doğrular: sayı mı, süreç var mı, korunan bir süreç mi?
pid_dogrula() {
    local pid="$1" sahip_uid

    if [[ ! "$pid" =~ ^[0-9]+$ ]]; then   #baştan sona sadece rakam mı diye kontrol eder.
        hata_yaz "Geçersiz PID: '$pid' (sadece rakam girilmeli)"
        return 1
    fi

    if [[ "$pid" -eq 1 || "$pid" -eq $$ ]]; then #betiğin kendi PID'i kendini yanlışlıkla  öldürmeyi önler 
        hata_yaz "PID $pid korumalı, işlem yapılmadı"
        return 1
    fi

    if [[ ! -d "/proc/$pid" ]]; then   #sadece çalışan süreçler için vardır.
        hata_yaz "PID $pid ile çalışan bir süreç yok"
        return 1
    fi

    sahip_uid="$(ps -o uid= -p "$pid" | tr -d ' ')"
    if (( EUID != 0 && sahip_uid != EUID )); then
        hata_yaz "PID $pid başka bir kullanıcıya ait (UID $sahip_uid), yetkiniz yok. Root yetkisi için sudo ile çalıştırın"
        return 1
    fi
}

surec_sonlandir() {
    local pid="$1"
    local ad cevap

    pid_dogrula "$pid" || return 1

    ad="$(ps -p "$pid" -o comm=)"
    if [[ "${ONAY_GEREKLI:-evet}" == "hayir" ]]; then
        cevap="e"
    else
        read -r -p "$pid ($ad) sonlandırılsın mı? (e/H): " cevap
    fi

    case "$cevap" in
        e|E)
            if kill -TERM "$pid" 2>> "$HATA_DOSYASI"; then   #kill -TERM  sürece kapan der zorla öldürmez.
                log_yaz "PID $pid ($ad) sonlandırıldı"
                echo "Süreç sonlandırıldı."
            else
                hata_yaz "PID $pid sonlandırılamadı (yetki yetersiz olabilir)"
                return 1
            fi
            ;;
        *)
            log_yaz "PID $pid sonlandırma iptal edildi"
            echo "İptal edildi."
            ;;
    esac
}
# Sürece sinyal gönderir. Durdurma ve devam ettirme bu ortak fonksiyonu kullanır.
surece_sinyal_gonder() {
    local pid="$1" sinyal="$2" eylem="$3"
    local ad

    pid_dogrula "$pid" || return 1
    ad="$(ps -p "$pid" -o comm=)"

    if kill -"$sinyal" "$pid" 2>> "$HATA_DOSYASI"; then
        log_yaz "PID $pid ($ad) $eylem"
        echo "PID $pid ($ad) $eylem."
    else
        hata_yaz "PID $pid için işlem yapılamadı (yetki yetersiz olabilir)"
        return 1
    fi
}

surec_durdur()       { surece_sinyal_gonder "$1" STOP "durduruldu"; }
surec_devam_ettir()  { surece_sinyal_gonder "$1" CONT "devam ettirildi"; }

surec_oncelik_degistir() {
    local pid="$1" deger="$2"
    local ad

    pid_dogrula "$pid" || return 1

    if [[ ! "$deger" =~ ^-?[0-9]+$ ]] || (( deger < -20 || deger > 19 )); then
        hata_yaz "Geçersiz öncelik: '$deger' (-20 ile 19 arasında tam sayı olmalı)"
        return 1
    fi

    if (( deger < 0 && EUID != 0 )); then
        hata_yaz "Negatif öncelik değeri için root yetkisi gerekir (sudo ile çalıştırın)"
        return 1
    fi

    ad="$(ps -p "$pid" -o comm=)"
    #Önceliği ayarlar.Sayı büyüdükçe süreç daha düşük öncelik alır.
    if renice -n "$deger" -p "$pid" > /dev/null 2>> "$HATA_DOSYASI"; then   
        log_yaz "PID $pid ($ad) önceliği $deger yapıldı"
        echo "PID $pid ($ad) önceliği $deger yapıldı."
    else
        hata_yaz "PID $pid önceliği değiştirilemedi (yetki yetersiz olabilir)"
        return 1
    fi
}
# CPU kullanım yüzdesi: top'un boşta (id) değerini 100'den çıkarır.
cpu_kullanimi() {
    local bosta
    bosta="$(LC_ALL=C top -bn2 -d1 \
        | grep '^%Cpu' \
        | tail -n 1 \
        | sed 's/.*[, ]\([0-9.]*\) id.*/\1/')"
    LC_ALL=C awk -v b="$bosta" 'BEGIN {printf "%.1f", 100 - b}'
}

# Bellek kullanım yüzdesi: kullanılan / toplam
bellek_kullanimi() {
    LC_ALL=C free | LC_ALL=C awk '/^Mem:/ {printf "%.1f", $3 / $2 * 100}'
}

# Kök dizinin disk doluluk yüzdesi
disk_kullanimi() {
    LC_ALL=C df -P / | awk 'NR==2 {gsub("%", "", $5); print $5}'
}

olcum_goster() {
    echo "CPU kullanımı    : %$(cpu_kullanimi)"
    echo "Bellek kullanımı : %$(bellek_kullanimi)"
    echo "Disk kullanımı   : %$(disk_kullanimi)"
}
# Ölçümleri eşiklerle karşılaştırır.
# Çıkış kodu: 0 = her şey normal, 1 = hata, 2 = en az bir eşik aşıldı.
esik_kontrol() {
# adlar, esikler, olcumler BASH dizisi
    local adlar=("CPU" "Bellek" "Disk") 
    local esikler=("$CPU_ESIGI" "$BELLEK_ESIGI" "$DISK_ESIGI")
    local olcumler
    local i asilan=0
# Bağımlılık kontrolü
    if ! command -v bc > /dev/null; then
        hata_yaz "bc kurulu değil (sudo apt install bc)"
        return 1
    fi

    olcumler=("$(cpu_kullanimi)" "$(bellek_kullanimi)" "$(disk_kullanimi)")

    for i in "${!adlar[@]}"; do  # Dizinin indekslerini verir. bc -l ondalıklı karşılaştırma yapar
        if (( $(echo "${olcumler[$i]} >= ${esikler[$i]}" | bc -l) )); then  
            uyari_yaz "${adlar[$i]} kullanımı %${olcumler[$i]} (eşik: %${esikler[$i]})"
            asilan=$((asilan + 1))
        fi
    done

    if (( asilan == 0 )); then
        echo "Tüm değerler eşiklerin altında."
        return 0
    fi
    return 2
}
# Anlık ölçümü CSV dosyasına ekler. Dosya yoksa başlık satırını da yazar.
olcum_kaydet() {
    local cpu bellek disk satir  # Değişkenleri yalnızca fonksiyon içinde tanımlarız çakışma olmasın diye

    cpu="$(cpu_kullanimi)"
    bellek="$(bellek_kullanimi)"
    disk="$(disk_kullanimi)"
    satir="$(date '+%F %T'),$cpu,$bellek,$disk"
    (( IZLEME_DURDU )) && return 0
    mkdir -p "$(dirname "$OLCUM_DOSYASI")" 2>> "$HATA_DOSYASI"
# Ölçüm dosyasının bulunduğu klasör yoksa oluşturur.
#-p ile hata vermeden ara klasörleri de oluşturur.

    if [[ ! -s "$OLCUM_DOSYASI" ]]; then
        echo "tarih,cpu,bellek,disk" 2>> "$HATA_DOSYASI" >> "$OLCUM_DOSYASI"
# Dosya hiç yoksa ilk olarak başlıkları yazar. 
    fi

    if echo "$satir" 2>> "$HATA_DOSYASI" >> "$OLCUM_DOSYASI"; then
        log_yaz "Ölçüm kaydedildi: $satir"
        echo "Kaydedildi: $satir"
# Satırı dosyaya eklemeyi dener. Başarılı olursa log_yaz ile günlük tutar.
# Yazma hatası olursa hata_yaz ile hata dosyasına yazar.
    else
        hata_yaz "Ölçüm dosyasına yazılamadı: $OLCUM_DOSYASI"
        return 1
    fi
}
# Ctrl+C gelince izlemeyi temiz kapatır.
# Ctrl+C gelince döngüyü bitirmek için bayrak kaldırır.
IZLEME_DURDU=0
izleme_isaretle() {
    IZLEME_DURDU=1
}

# Belirli aralıklarla ölçer ve eşikleri kontrol eder. Ctrl+C ile durdurulur.
olcum_izle() {
    local aralik="${1:-$IZLEME_ARALIGI}"
    local uyku_pid

    if [[ ! "$aralik" =~ ^[0-9]+$ ]] || (( aralik < 1 )); then
        hata_yaz "Geçersiz aralık: '$aralik' (1 veya daha büyük tam sayı olmalı)"
        return 1
    fi

    IZLEME_DURDU=0
    trap izleme_isaretle INT TERM
    log_yaz "İzleme başladı (aralık: $aralik saniye)"
    echo "İzleme başladı, durdurmak için Ctrl+C (aralık: $aralik saniye)"

    while (( IZLEME_DURDU == 0 )); do
        olcum_kaydet
        esik_kontrol
        sleep "$aralik" &
        uyku_pid=$!
        wait "$uyku_pid"
    done

    kill "$uyku_pid" 2> /dev/null
    echo
    log_yaz "İzleme durduruldu"
}
# CSV'deki ölçüm verilerinden ortalama ve en yüksek değerleri hesaplayıp
# hem terminale yazdırır hem de zaman damgalı bir rapor dosyasına kaydeder.

rapor_uret() {
    local rapor_dosyasi
    # Dosya var mı ve boyutu sıfır bayttan büyük mü diye kontrol eder.
    if [[ ! -s "$OLCUM_DOSYASI" ]]; then  
        hata_yaz "Ölçüm dosyası yok veya boş: $OLCUM_DOSYASI (önce --olc veya --izle çalıştırın)"
        return 1
    fi
# Rapor dosyası yoksa oluşturur.
    mkdir -p "$RAPOR_DIZINI" 2>> "$HATA_DOSYASI"
# İçinde tarih ve saat yazan benzersiz dosya ismini oluşturur.
    rapor_dosyasi="$RAPOR_DIZINI/rapor_$(date '+%Y%m%d_%H%M%S').txt"

    {
        echo "Süreç ve Kaynak İzleyici Raporu"
        echo "Oluşturulma  : $(date '+%F %T')"
        echo "Kaynak dosya : $OLCUM_DOSYASI"
        echo
# Ondalık ayırıcı ve sıralama kurallarındaki bozulmaları önlemek için kullanılır(LC_ALL=C)
# Sütun ayırıcı olarak virgül (,) kullanır.
        LC_ALL=C awk -F',' ' 
# Başlık satırını atlamak için NR>1 ve 4 sütun için NF==4
            NR > 1 && NF == 4 {
                n++
                if (n == 1) ilk = $1
                son = $1
# CPU, Bellek ve Disk sütunlarına karşılık gelen 2. ile 4. sütunlar arasında döner.
                for (i = 2; i <= 4; i++) {
                    toplam[i] += $i
# Mevcut değeri 0 ekleyerek en yüksek değerle karşılaştırır. (Metin/sayı dönüşümünü kesinleştirmek için)
                    if ($i + 0 > enyuksek[i] + 0) enyuksek[i] = $i
                }
            }
            END {
                if (n == 0) { print "Rapor için geçerli ölçüm yok."; exit }
                printf "Ölçüm sayısı : %d\n", n
                printf "İlk ölçüm    : %s\n", ilk
                printf "Son ölçüm    : %s\n\n", son
                printf "%-8s %10s %12s\n", "", "Ortalama", "En yuksek"  # Hizalı tablo başlıkları
                printf "%-8s %9.1f%% %11.1f%%\n", "CPU", toplam[2] / n, enyuksek[2] 
                printf "%-8s %9.1f%% %11.1f%%\n", "Bellek", toplam[3] / n, enyuksek[3]
                printf "%-8s %9.1f%% %11.1f%%\n", "Disk", toplam[4] / n, enyuksek[4]
            }' "$OLCUM_DOSYASI"
    } 2>> "$HATA_DOSYASI" | tee "$rapor_dosyasi"

    log_yaz "Rapor oluşturuldu: $rapor_dosyasi"
    echo
    echo "Rapor kaydedildi: $rapor_dosyasi"
}
