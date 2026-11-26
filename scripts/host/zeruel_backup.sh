#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Zeruel
#  File  : /root/zeruel_backup.sh
#  Pakai : sh /root/zeruel_backup.sh <tahap>
#  Tahap : tmp no6 paket | dengar17 show17 test18 no19 isolasi19 dengar19 show19 test19
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.82
PREFIX=29
MASK=255.255.255.248
GW=192.222.4.81

# ---------- fungsi bantu ----------
setip() { # setip <iface> <ip/prefix> <keterangan>
  if [ ! -e "/sys/class/net/$1" ]; then
    echo "  !! $1 tidak ada di node ini ($3). Cek peta interface di atas."
    return 1
  fi
  ip addr flush dev "$1"
  ip addr add "$2" dev "$1"
  ip link set dev "$1" up
  echo "   $1 = $2  ($3)"
}
cek() { # cek <ip> <keterangan>  -> ping 2x dan tampilkan ringkasannya
  out=$(ping -c 2 -W 2 "$1" 2>&1); rc=$?
  ring=$(echo "$out" | grep 'transmitted')
  if [ $rc -eq 0 ]; then st="OK   "; else st="GAGAL"; fi
  echo "  [$st] $2 ($1) -> $ring"
}
dns_on() { # resolver untuk apt / ping nama domain (soal 4)
  printf 'nameserver 8.8.8.8\nnameserver 1.1.1.1\n' > /etc/resolv.conf
}
pkg_install() { # pasang paket, debinet (apt) atau alpinet (apk)
  if command -v apt-get >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@"
  elif command -v apk >/dev/null 2>&1; then
    # nama paket Alpine berbeda: conntrack -> conntrack-tools, netcat-traditional tidak ada
    pk=""
    for x in "$@"; do
      case $x in conntrack) pk="$pk conntrack-tools" ;; netcat-traditional) ;; *) pk="$pk $x" ;; esac
    done
    apk add --no-cache $pk
  else
    echo "  !! tidak ada apt-get maupun apk"; return 1
  fi
}
ipt_fix() { # kalau iptables (nft) tidak cocok dengan kernel, pindah ke iptables-legacy
  iptables -S >/dev/null 2>&1 && return 0
  if command -v update-alternatives >/dev/null 2>&1; then
    update-alternatives --set iptables /usr/sbin/iptables-legacy >/dev/null 2>&1
    update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy >/dev/null 2>&1
  elif command -v iptables-legacy >/dev/null 2>&1; then   # Alpine: arahkan ke versi legacy
    mkdir -p /usr/local/sbin
    for t in iptables iptables-save iptables-restore; do
      command -v $t-legacy >/dev/null 2>&1 && ln -sf "$(command -v $t-legacy)" /usr/local/sbin/$t
    done
    hash -r 2>/dev/null
  fi
  iptables -S >/dev/null 2>&1
}

pasang_ip() { # IP + gateway + DNS, langsung aktif (belum permanen)
  ip addr flush dev $IFC
  ip addr add $IP/$PREFIX dev $IFC
  ip link set dev $IFC up
  ip route replace default via $GW
  dns_on
}

tmp() { # soal 3-5: IP dan gateway SEMENTARA untuk node uji
  echo "== IP sementara (soal 3-5) di $(hostname)"
  pasang_ip
  ip -br a show $IFC; ip route
  cek $GW "gateway"
}

no6() { # soal 6: IP statis permanen (bertahan setelah restart)
  echo "== Soal 6: IP statis permanen di $(hostname)"
  mkdir -p /etc/network
  cat > /etc/network/interfaces <<IFACE
auto lo
iface lo inet loopback

auto $IFC
iface $IFC inet static
    address $IP
    netmask $MASK
    gateway $GW
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
IFACE
  # /etc/network/interfaces dibaca GNS3 setiap node dinyalakan -> permanen.
  # Baris di bawah menerapkannya sekarang juga tanpa perlu restart.
  pasang_ip
  ip -br a show $IFC; ip route
  cek $GW "gateway"
}

paket() { dns_on; pkg_install iptables; ipt_fix; iptables --version; }

# =========================== SOAL 17 ===========================
dengar17() { # listener TCP 9000, pesan masuk -> /root/pesan-9000.log
  pkill -f "PORT-9000;" 2>/dev/null; pkill -f "nc -l -p 9000" 2>/dev/null
  : > /root/pesan-9000.log
  nohup sh -c ": PORT-9000; while true; do nc -l -p 9000 </dev/null >> /root/pesan-9000.log 2>/dev/null || sleep 1; done" >/dev/null 2>&1 &
  sleep 1
  echo "== listener TCP 9000 $(hostname) aktif -> /root/pesan-9000.log"
  ss -ltn 2>/dev/null | grep -E 'State|:9000 ' || netstat -ltn | grep ':9000 '
}
show17() { echo "== Pesan yang diterima $(hostname) di port 9000:"; cat /root/pesan-9000.log; }

# =========================== SOAL 18 ===========================
test18() {
  echo "== Uji soal 18 dari Zeruel (dalam zona): boleh memulai koneksi ke mana saja, balasan tetap sampai"
  echo "-- ping Lilith:"; ping -c 3 -W 2 192.222.4.74
  echo "-- ping Seele 8.8.8.8:"; ping -c 3 -W 2 8.8.8.8
  echo "-- TCP ke Tokyo3-Core port 80:"
  t0=$(date +%s); jawab=$(nc -w 3 192.222.4.106 80 </dev/null 2>/dev/null); rc=$?; t1=$(date +%s)
  echo "  -> nc Tokyo3-Core 192.222.4.106:80  exit=$rc  durasi=$((t1-t0))s  ${jawab:+jawaban: $jawab}"
}

# =========================== SOAL 19 ===========================
PENGKHIANAT19=192.222.4.83   # Armisael

no19() { # isolasi Armisael: semua paket DARI dan KE Armisael dibuang (dipasang di luar Armisael)
  echo "== Soal 19: isolasi Armisael ($PENGKHIANAT19) di $(hostname)"
  command -v iptables >/dev/null || paket >/dev/null
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -N ISOLASI19 2>/dev/null || iptables -F ISOLASI19
  iptables -A ISOLASI19 -s $PENGKHIANAT19 -j DROP     # apa pun yang DIKIRIM Armisael
  iptables -A ISOLASI19 -d $PENGKHIANAT19 -j DROP     # apa pun yang DITUJUKAN ke Armisael
  for c in INPUT OUTPUT; do
    while iptables -D $c -j ISOLASI19 2>/dev/null; do :; done
    iptables -I $c 1 -j ISOLASI19                     # urutan 1: sebelum rule lain (termasuk soal 18)
  done
  echo; iptables -S
}

isolasi19() {
  echo "== Counter isolasi soal 19 di $(hostname)"
  for c in INPUT OUTPUT; do iptables -L $c -n -v --line-numbers | head -n 3; echo; done
  iptables -L ISOLASI19 -n -v --line-numbers
}

# ---------- SOAL 19: listener TCP 9000 ----------
dengar19() { # listener TCP 9000, pesan masuk -> /root/pesan-9000.log
  pkill -f "PORT-9000;" 2>/dev/null; pkill -f "nc -l -p 9000" 2>/dev/null
  : > /root/pesan-9000.log
  nohup sh -c ": PORT-9000; while true; do nc -l -p 9000 </dev/null >> /root/pesan-9000.log 2>/dev/null || sleep 1; done" >/dev/null 2>&1 &
  sleep 1
  echo "== listener TCP 9000 $(hostname) aktif -> /root/pesan-9000.log"
  ss -ltn 2>/dev/null | grep -E 'State|:9000([[:space:]]|$)' || netstat -ltn | grep ':9000 '
}
show19() { echo "== Pesan yang diterima $(hostname) di port 9000:"; cat /root/pesan-9000.log; }

coba19() { # coba19 <ip> <port> <nama> : ping 2x lalu nc -w 3, cetak hasil ringkas
  if ping -c 2 -W 2 "$1" >/dev/null 2>&1; then p="BERHASIL"; else p="GAGAL   "; fi
  t0=$(date +%s)
  echo "Halo $3, ini pesan dari $(hostname) (soal 19)" | nc -w 3 "$1" "$2" >/dev/null 2>&1; rc=$?
  t1=$(date +%s)
  if [ $rc = 0 ]; then n="BERHASIL"; else n="GAGAL   "; fi
  printf "  %-22s ping: %s   nc %-5s: %s (exit=%s, %ss)\n" "$3 ($1)" "$p" "$2" "$n" "$rc" "$((t1-t0))"
}
test19() {
  echo "== Uji soal 19 dari $(hostname): Seele dan Lilith BERHASIL, Armisael GAGAL"
  coba19 8.8.8.8 53 "Seele"
  coba19 192.222.4.74 9000 "Lilith"
  coba19 192.222.4.83 9000 "Armisael"
}

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  dengar17) dengar17 ;;
  show17) show17 ;;
  test18) test18 ;;
  no19) no19 ;;
  isolasi19) isolasi19 ;;
  dengar19) dengar19 ;;
  show19) show19 ;;
  test19) test19 ;;
  *) echo "Pakai: sh /root/zeruel_backup.sh {tmp|no6|paket|dengar17|show17|test18|no19|isolasi19|dengar19|show19|test19}" ;;
esac
