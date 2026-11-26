#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Unit-01
#  File  : /root/unit-01_backup.sh
#  Pakai : sh /root/unit-01_backup.sh <tahap>
#  Tahap : tmp no6 paket test6 | test10 test13 test14
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.66
PREFIX=29
MASK=255.255.255.248
GW=192.222.4.65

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

test6() {
  echo "== Uji soal 6 di Unit-01"
  ip -br a
  ip route
  echo "--- /etc/network/interfaces (tersimpan, dipakai lagi saat restart):"
  cat /etc/network/interfaces
  ping -c 3 $GW
}

# =========================== SOAL 10 ===========================
test10() {
  echo "== Uji soal 10 dari Unit-01"
  echo "-- ke internet (Seele 8.8.8.8):"
  ping -c 3 -W 2 8.8.8.8
  echo "-- ke Lilith (antar-LAN):"
  ping -c 2 -W 2 192.222.4.74
}

# =========================== SOAL 13 ===========================
NCV=""
coba13() { # coba13 <port> : kirim pesan ke Balthasar, cetak exit code dan durasi
  t0=$(date +%s)
  echo "Halo Magi-Balthasar, ini pesan dari $(hostname) ke port $1" | nc $NCV -w 3 192.222.4.59 $1; rc=$?
  t1=$(date +%s)
  echo "  -> nc Magi-Balthasar 192.222.4.59:$1  exit=$rc  durasi=$((t1-t0))s"
}
test13() {
  echo "== Uji soal 13 dari Unit-01 (Pilot): nc ke Balthasar port 5000 dan 5001 harus BERHASIL (exit=0)"
  coba13 5000
  coba13 5001
}

# =========================== SOAL 14 ===========================
test14() {
  echo "== Uji soal 14 dari Unit-01 (Pilot), $(TZ=WIB-7 date '+%a %H:%M') WIB"
  echo "-- ping Pen-Pen:"
  ping -c 3 -W 2 192.222.3.195
  echo "-- TCP 80 Pen-Pen:"
  t0=$(date +%s)
  nc -w 3 192.222.3.195 80 </dev/null; rc=$?
  t1=$(date +%s)
  echo "  -> nc Pen-Pen 192.222.3.195:80  exit=$rc  durasi=$((t1-t0))s"
}

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  test6) test6 ;;
  test10) test10 ;;
  test13) test13 ;;
  test14) test14 ;;
  *) echo "Pakai: sh /root/unit-01_backup.sh {tmp|no6|paket|test6|test10|test13|test14}" ;;
esac
