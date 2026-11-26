#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Magi-Balthasar
#  File  : /root/magi-balthasar_backup.sh
#  Pakai : sh /root/magi-balthasar_backup.sh <tahap>
#  Tahap : tmp no6 paket no7 show7 | test11 no13 test13
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.59
PREFIX=29
MASK=255.255.255.248
GW=192.222.4.57
PORTS="5000 5001"      # port listener sesuai glosarium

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

nc_traditional() { # soal 7/8: netcat-traditional (+ iptables untuk soal berikutnya)
  dns_on
  pkg_install iptables netcat-traditional
  if command -v apt-get >/dev/null 2>&1; then
    update-alternatives --set nc /bin/nc.traditional >/dev/null 2>&1
  else
    echo "  !! PERINGATAN: node ini alpinet. netcat-traditional hanya ada di Debian,"
    echo "     jadi yang dipakai nc busybox. Untuk node MAGI (soal 7 mewajibkan netcat-traditional),"
    echo "     ganti node ke debinet. Untuk Pen-Pen dan Tokyo3-Core, nc busybox sudah cukup."
  fi
  ipt_fix
  echo "   $(nc -h 2>&1 | head -n 1)"
  echo "   $(iptables --version)"
}
henti() { # henti <port> : matikan listener/server di port itu
  [ -f /root/.nc-$1.pid ] && kill $(cat /root/.nc-$1.pid) 2>/dev/null
  pkill -f "PORT-$1;" 2>/dev/null
  pkill -f "nc -l -p $1( |\$)" 2>/dev/null
  rm -f /root/.nc-$1.pid
}

dengar() { # dengar <port> : listener TCP yang terus hidup, pesan masuk ke /root/pesan-<port>.log
  henti $1
  : > /root/pesan-$1.log
  nohup sh -c ": PORT-$1; while true; do nc -l -p $1 </dev/null >> /root/pesan-$1.log 2>/dev/null || sleep 1; done" >/dev/null 2>&1 &
  echo $! > /root/.nc-$1.pid
  echo "   listener TCP $1 aktif -> /root/pesan-$1.log"
}

no7() {
  echo "== Soal 7: aktifkan $(hostname)"
  nc_traditional || return 1
  for p in $PORTS; do dengar $p; done
  sleep 1; ss -ltn 2>/dev/null || netstat -ltn
}

show7() {
  for p in $PORTS; do
    echo "== Pesan yang diterima $(hostname) di port $p:"
    cat /root/pesan-$p.log
  done
}

# =========================== SOAL 11 ===========================
test11() {
  echo "== Uji soal 11 dari Magi-Balthasar (satu switch dengan Casper): ping harus GAGAL"
  ping -c 3 -W 2 192.222.4.58
  echo "-- layanan TCP 5000 Casper tetap hidup:"
  t0=$(date +%s)
  echo "Halo Magi-Casper, ini pesan dari $(hostname) ke port 5000" | nc -w 3 192.222.4.58 5000; rc=$?
  t1=$(date +%s)
  echo "  -> nc Magi-Casper 192.222.4.58:5000  exit=$rc  durasi=$((t1-t0))s"
}

# =========================== SOAL 13 ===========================
# Yang boleh menyambung ke TCP 5000/5001: Casper + semua Pilot (glosarium)
#   Magi-Casper 192.222.4.58 | Unit-01 .4.66 | Unit-02 .4.67 | Unit-00 .4.68 | Sachiel 192.222.3.130
IZIN13="192.222.4.58 192.222.4.66 192.222.4.67 192.222.4.68 192.222.3.130"

no13() { # Brankas Balthasar: port 5000/5001 hanya untuk Casper + Pilot, sisanya ditolak seketika (TCP RST)
  echo "== Soal 13: Brankas Balthasar"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -N BRANKAS 2>/dev/null || iptables -F BRANKAS          # chain khusus, aman dijalankan ulang
  for ip in $IZIN13; do
    iptables -A BRANKAS -s $ip -j ACCEPT                           # Casper dan Pilot diizinkan
  done
  iptables -A BRANKAS -p tcp -j REJECT --reject-with tcp-reset     # lainnya langsung ditolak (RST), bukan DROP
  while iptables -D INPUT -p tcp -m multiport --dports 5000,5001 -j BRANKAS 2>/dev/null; do :; done
  iptables -I INPUT 1 -p tcp -m multiport --dports 5000,5001 -j BRANKAS   # hanya port 5000/5001 yang diperiksa
  echo; iptables -S
}

test13() {
  echo "== Uji soal 13 di Balthasar"
  echo "-- rule INPUT dan chain BRANKAS (lihat counter):"
  iptables -L INPUT -n -v --line-numbers
  echo; iptables -L BRANKAS -n -v --line-numbers
  echo "-- lalu lintas lain tidak terganggu: ping Seele 8.8.8.8"
  ping -c 3 -W 2 8.8.8.8
  echo "-- listener tetap LISTEN:"
  ss -ltn 2>/dev/null | grep -E 'State|:500[01] ' || netstat -ltn | grep -E ':500[01] '
}

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  no7) no7 ;;
  show7) show7 ;;
  test11) test11 ;;
  no13) no13 ;;
  test13) test13 ;;
  *) echo "Pakai: sh /root/magi-balthasar_backup.sh {tmp|no6|paket|no7|show7|test11|no13|test13}" ;;
esac
