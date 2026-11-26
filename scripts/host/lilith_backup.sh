#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Lilith
#  File  : /root/lilith_backup.sh
#  Pakai : sh /root/lilith_backup.sh <tahap>
#  Tahap : tmp no6 paket test4 test7 test8 | test9 test11 test13 test14 test15 test16 test17 test18 dengar19 show19
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.74
PREFIX=29
MASK=255.255.255.248
GW=192.222.4.73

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

test4() {
  echo "== Uji soal 4 dari $(hostname)"
  ping -c 3 8.8.8.8
  ping -c 3 deb.debian.org
}
kirim() { # kirim <ip> <port> <nama> : kirim satu pesan lewat nc
  t0=$(date +%s)
  echo "Halo $3, ini pesan dari $(hostname) ke port $2" | nc -w 3 "$1" "$2"; rc=$?
  t1=$(date +%s)
  echo "  -> $3 $1:$2  exit=$rc  durasi=$((t1-t0))s"
}
ambil() { # ambil <ip> <port> <nama> : sambung dan tampilkan jawaban server
  echo "== nc $1 $2  ($3)"
  t0=$(date +%s)
  nc -w 3 "$1" "$2" </dev/null; rc=$?
  t1=$(date +%s)
  echo "   exit=$rc  durasi=$((t1-t0))s"
}
test7() {
  echo "== Uji soal 7: Lilith mengirim pesan ke MAGI"
  kirim 192.222.4.58 5000 "Magi-Casper"
  kirim 192.222.4.59 5000 "Magi-Balthasar"
  kirim 192.222.4.59 5001 "Magi-Balthasar"
  kirim 192.222.4.60 5000 "Magi-Melchior"
}
test8() {
  echo "== Uji soal 8: kondisi normal Pen-Pen dan Tokyo3-Core"
  ambil 192.222.3.195 80   "Pen-Pen"
  ambil 192.222.4.106 80   "Tokyo3-Core"
  ambil 192.222.4.106 8080 "Tokyo3-Core"
  echo "== Port yang tidak dilayani harus langsung gagal (durasi 0s), bukan menunggu 3s:"
  ambil 192.222.3.195 22   "Pen-Pen"
  ambil 192.222.4.106 22   "Tokyo3-Core"
}

# =========================== SOAL 9 & 11 ===========================
test9() {
  echo "== Uji soal 9 dari Lilith: ping Armisael"
  ping -c 3 -W 2 192.222.4.83
}
test11() {
  echo "== Uji soal 11 dari Lilith: ping ke Casper harus GAGAL"
  ping -c 3 -W 2 192.222.4.58
  echo "-- layanan TCP 5000 Casper tetap hidup:"
  kirim 192.222.4.58 5000 "Magi-Casper"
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
  echo "== Uji soal 13 dari Lilith: nc ke Balthasar port 5000 dan 5001 harus DITOLAK seketika (exit=1, durasi 0s)"
  coba13 5000
  coba13 5001
}

# =========================== SOAL 14 ===========================
test14() {
  echo "== Uji soal 14 dari Lilith (Staf Geofront), $(TZ=WIB-7 date '+%a %H:%M') WIB"
  echo "-- ping Pen-Pen:"
  ping -c 3 -W 2 192.222.3.195
  echo "-- TCP 80 Pen-Pen:"
  t0=$(date +%s)
  nc -w 3 192.222.3.195 80 </dev/null; rc=$?
  t1=$(date +%s)
  echo "  -> nc Pen-Pen 192.222.3.195:80  exit=$rc  durasi=$((t1-t0))s"
}

# =========================== SOAL 15 ===========================
test15() {
  echo "== Uji soal 15 dari Lilith ke Tokyo3-Core (192.222.4.106)"
  echo "-- 1) ping rapat: 10 ping/detik (-i 0.1 -c 50), sebagian harus hilang"
  ping -i 0.1 -c 50 -q 192.222.4.106
  echo; echo "-- jeda 3 detik supaya jatah limit terisi lagi"; sleep 3
  echo "-- 2) ping biasa: 1 ping/detik, semuanya harus berhasil"
  ping -c 5 192.222.4.106
}

# =========================== SOAL 16 ===========================
ketuk16() { # ketuk16 <port> : nc -w 3 ke Tokyo3-Core, cetak jawaban, exit code, durasi
  t0=$(date +%s)
  jawab=$(nc -w 3 192.222.4.106 $1 </dev/null 2>/dev/null); rc=$?
  t1=$(date +%s)
  echo "  -> Tokyo3-Core:$1  exit=$rc  durasi=$((t1-t0))s  ${jawab:+jawaban: $jawab}"
}
test16() {
  echo "== Uji soal 16 dari Lilith (klien lain): 80/8080 berhasil, counter SCAN16 tidak boleh naik"
  for p in 22 23 3306 80 8080; do ketuk16 $p; done
}

# =========================== SOAL 17 ===========================
test17() {
  echo "== Pembanding soal 17 dari Lilith: pesan ke Zeruel 192.222.4.82:9000 (bukan dari Casper, tidak dialihkan)"
  echo "Halo Zeruel, ini pesan dari Lilith (soal 17, pembanding)" | nc -w 3 192.222.4.82 9000; echo "  -> exit=$?"
}

# =========================== SOAL 18 ===========================
test18() {
  echo "== Uji soal 18 dari Lilith (luar zona, bukan Terminal): semua harus GAGAL"
  echo "-- ping Zeruel (Switch-Monolith):"; ping -c 3 -W 2 192.222.4.82
  echo "-- ping Radar-Array (Switch-Radar):"; ping -c 3 -W 2 192.222.4.90
  echo "-- TCP ke Zeruel port 9000:"
  t0=$(date +%s); echo "Halo Zeruel dari Lilith (soal 18)" | nc -w 3 192.222.4.82 9000; rc=$?; t1=$(date +%s)
  echo "  -> nc Zeruel 192.222.4.82:9000  exit=$rc  durasi=$((t1-t0))s"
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

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  test4) test4 ;;
  test7) test7 ;;
  test8) test8 ;;
  test9) test9 ;;
  test11) test11 ;;
  test13) test13 ;;
  test14) test14 ;;
  test15) test15 ;;
  test16) test16 ;;
  test17) test17 ;;
  test18) test18 ;;
  dengar19) dengar19 ;;
  show19) show19 ;;
  *) echo "Pakai: sh /root/lilith_backup.sh {tmp|no6|paket|test4|test7|test8|test9|test11|test13|test14|test15|test16|test17|test18|dengar19|show19}" ;;
esac
