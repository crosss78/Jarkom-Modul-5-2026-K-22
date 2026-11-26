#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Magi-Casper
#  File  : /root/magi-casper_backup.sh
#  Pakai : sh /root/magi-casper_backup.sh <tahap>
#  Tahap : tmp no6 paket no7 show7 | no11 test11 diag12 no12 test12 test13 test17 test18 simpan20 hapus20 pulih20 cek20 test20
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.58
PREFIX=29
MASK=255.255.255.248
GW=192.222.4.57
PORTS="5000"      # port listener sesuai glosarium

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
no11() { # Casper jadi hantu: echo-request masuk dibuang diam-diam (DROP, bukan REJECT)
  echo "== Soal 11: Casper menjadi hantu"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -C INPUT -p icmp --icmp-type echo-request -j DROP 2>/dev/null \
    || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j DROP
  echo; iptables -S
}

test11() {
  echo "== Uji soal 11 dari Casper: Casper tetap boleh ping siapa saja"
  cek 192.222.4.59 "Magi-Balthasar"
  cek 192.222.4.74 "Lilith"
  echo "-- counter rule ping masuk yang dibuang:"
  iptables -L INPUT -n -v --line-numbers | grep -E 'num|icmp'
  echo "-- layanan TCP 5000 tetap LISTEN:"
  ss -ltn 2>/dev/null | grep -E 'State|:5000 ' || netstat -ltn | grep 5000
}

# =========================== SOAL 12 ===========================
diag12() { # cari penyebab Casper tidak bisa ping/apt dan TCP 5000 tidak bisa diakses
  echo "== Diagnosis soal 12 di Casper"
  iptables -S
  s=$(iptables -S)
  case "$s" in
    *"-P INPUT DROP"*) echo "  [OK   ] policy INPUT DROP (tujuan hardening, dipertahankan)" ;;
    *) echo "  [INFO ] policy INPUT bukan DROP" ;;
  esac
  if echo "$s" | grep -q -- '--ctstate RELATED,ESTABLISHED -j ACCEPT'; then
    echo "  [OK   ] balasan koneksi (ESTABLISHED,RELATED) diterima"
  else
    echo "  [RUSAK] tidak ada rule ESTABLISHED,RELATED: balasan untuk koneksi yang dibuka Casper sendiri (ping, DNS, HTTP apt) ikut dibuang policy DROP"
  fi
  echo "$s" | grep -qE -- '^-A INPUT -p icmp -j DROP$' \
    && echo "  [RUSAK] '-A INPUT -p icmp -j DROP' membuang SEMUA ICMP, termasuk echo-reply untuk ping milik Casper"
  echo "$s" | grep -qE -- '^-A OUTPUT .*-p udp .*--dport 53 .*-j (DROP|REJECT)' \
    && echo "  [RUSAK] OUTPUT membuang UDP 53: query DNS Casper tidak pernah keluar, apt-get gagal me-resolve mirror"
  if echo "$s" | grep -qE -- '^-A INPUT .*-p tcp .*--dport 5000 .*-j ACCEPT'; then
    echo "  [OK   ] TCP 5000 diizinkan"
  else
    echo "  [RUSAK] tidak ada izin TCP 5000: SYN dari Unit-00 ke layanan MAGI dibuang policy DROP"
  fi
  echo "-- gejala:"
  if ping -c 2 -W 2 8.8.8.8 >/dev/null 2>&1; then echo "   ping 8.8.8.8       : berhasil"; else echo "   ping 8.8.8.8       : GAGAL"; fi
  if getent hosts deb.debian.org >/dev/null 2>&1; then echo "   DNS deb.debian.org : berhasil"; else echo "   DNS deb.debian.org : GAGAL"; fi
}

no12() { # susun ulang firewall Casper: policy INPUT tetap DROP, hanya yang perlu dibuka
  echo "== Soal 12: perbaikan firewall Casper (policy INPUT tetap DROP)"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -P INPUT DROP                                              # tujuan hardening dipertahankan
  iptables -P OUTPUT ACCEPT
  iptables -F INPUT
  iptables -F OUTPUT                                                  # buang blokir DNS keluar
  iptables -A INPUT -i lo -j ACCEPT                                   # loopback
  iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT   # balasan koneksi milik Casper
  iptables -A INPUT -p icmp --icmp-type echo-request -j DROP          # soal 11: tetap tidak bisa di-ping
  iptables -A INPUT -p tcp --dport 5000 -j ACCEPT                     # layanan MAGI (soal 7)
  echo; iptables -S
}

test12() {
  echo "== Uji soal 12 di Casper"
  ping -c 3 8.8.8.8
  echo "-- apt-get update:"
  apt-get update; echo "   exit=$?"
  echo; iptables -L INPUT -n -v --line-numbers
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
  echo "== Uji soal 13 dari Magi-Casper: nc ke Balthasar port 5000 dan 5001 harus BERHASIL (exit=0)"
  coba13 5000
  coba13 5001
}

# =========================== SOAL 17 ===========================
test17() {
  echo "== Uji soal 17 dari Casper: kirim pesan ke IP Zeruel 192.222.4.82:9000"
  (echo "Halo Zeruel, ini pesan rahasia dari Magi-Casper (soal 17)"; sleep 2) | nc -v -w 3 192.222.4.82 9000 &
  sleep 1
  echo "-- koneksi yang dilihat Casper (lawan bicara = Zeruel):"
  ss -tn 2>/dev/null | grep -E 'State|:9000([[:space:]]|$)'
  wait
  echo "-- ping ke Zeruel (tidak dialihkan):"
  ping -c 3 -W 2 192.222.4.82
  echo "== SELESAI. Segera (kurang dari 30 detik) jalankan: sh /root/fuyutsuki_backup.sh test17"
}

# =========================== SOAL 18 ===========================
test18() {
  echo "== Uji soal 18 dari Casper (subnet Terminal): ping ke zona harus BERHASIL"
  echo "-- ping Zeruel (Switch-Monolith):"; ping -c 3 -W 2 192.222.4.82
  echo "-- ping Radar-Array (Switch-Radar):"; ping -c 3 -W 2 192.222.4.90
}

# =========================== SOAL 20 ===========================
NAMA20=$(hostname | tr 'A-Z' 'a-z')        # gendou / shigeru / magi-casper
RULES20=/root/$NAMA20.rules                 # hasil iptables-save
RUTE20=/root/$NAMA20.sh                     # script pemulihan rute
HITUNG20=/root/$NAMA20.hitung               # catatan jumlah baris tiap tahap

hitung20() { # hitung20 <label> : catat jumlah baris iptables -S, iptables -t nat -S, dan ip route
  a=$(iptables -S | wc -l); b=$(iptables -t nat -S | wc -l); c=$(ip route show | wc -l)
  printf "%-10s %-12s %-18s %s\n" "$1" "$a" "$b" "$c" >> $HITUNG20
  echo "   [$1] iptables -S: $a baris | iptables -t nat -S: $b baris | ip route: $c baris"
}

simpan20() { # 1) simpan rule (iptables-save) dan buat script pemulihan rute
  echo "== Soal 20: simpan keadaan $NAMA20"
  command -v iptables-save >/dev/null || paket >/dev/null
  if [ -s $RULES20 ] && [ "$(iptables -S | grep -c '^-A')" = 0 ]; then
    echo "  !! rule sekarang KOSONG (sudah hapus20?). Simpan dibatalkan supaya $RULES20 tidak tertimpa."
    echo "     Jalankan pulih20 dulu, atau hapus $RULES20 kalau memang ingin menyimpan ulang."; return 1
  fi
  iptables-save > $RULES20 && echo "   rule disimpan ke $RULES20 ($(grep -c '^-A' $RULES20) rule)"
  if [ -f $RUTE20 ] && ! grep -q 'K22-SOAL20' $RUTE20; then
    cp $RUTE20 $RUTE20.bak-lama && echo "   (file lama $RUTE20 dicadangkan ke $RUTE20.bak-lama)"
  fi
  NATIF=$(cat /root/.nat_if 2>/dev/null)
  {
    echo "#!/bin/sh"
    echo "# K22-SOAL20: pemulihan rute $(hostname), dibuat oleh simpan20 pada $(date '+%F %T')"
    echo "# Hanya rute yang kami tambahkan sendiri (rute statis + default route)."
    echo "# 'ip route replace' = membuat rute kalau belum ada, menimpa kalau sudah ada -> tidak pernah dobel."
    ip route show | grep ' via ' | { [ -n "$NATIF" ] && grep -v " dev $NATIF" || cat; } | \
      awk '{d=$1; for(i=2;i<=NF;i++){ if($i=="via") v=$(i+1); if($i=="dev") e=$(i+1) } print "ip route replace " d " via " v " dev " e }'
    echo 'echo "   rute $(hostname) dipulihkan dengan ip route replace"'
  } > $RUTE20
  chmod +x $RUTE20
  echo "   script rute: $RUTE20 ($(grep -c '^ip route replace' $RUTE20) rute)"
  echo "-- isi $RUTE20:"; sed 's/^/     /' $RUTE20
  : > $HITUNG20
  printf "%-10s %-12s %-18s %s\n" "tahap" "iptables -S" "iptables -t nat -S" "ip route" >> $HITUNG20
  hitung20 asli
}

hapus20() { # 2) hapus SEMUA rule (filter + nat) dan rute yang kami tambahkan sendiri
  echo "== Soal 20: hapus semua rule dan rute buatan sendiri di $NAMA20"
  [ -f $RULES20 ] && [ -f $RUTE20 ] || { echo "  !! jalankan simpan20 dulu"; return 1; }
  for t in filter nat mangle raw; do iptables -t $t -F 2>/dev/null; iptables -t $t -X 2>/dev/null; done
  for c in INPUT FORWARD OUTPUT; do iptables -P $c ACCEPT; done
  grep '^ip route replace' $RUTE20 | while read -r _ _ _ dst _; do
    ip route del $dst 2>/dev/null && echo "   hapus rute: $dst"
  done
  echo "-- sisa rule:"; iptables -S; iptables -t nat -S
  echo "-- sisa rute:"; ip route show
  hitung20 dihapus
}

pulih20() { # 3) pulihkan: iptables-restore + script rute (jalankan 2x berturut-turut)
  n=$(grep -c '^pulih-' $HITUNG20 2>/dev/null); n=$((n+1))
  echo "== Soal 20: pemulihan ke-$n di $NAMA20"
  command -v iptables-restore >/dev/null || paket >/dev/null
  iptables-restore < $RULES20 && echo "   iptables-restore < $RULES20 : OK"
  sh $RUTE20
  hitung20 pulih-$n
}

cek20() { # 4) bandingkan jumlah baris: asli, dihapus, pulih-1, pulih-2
  echo "== Soal 20: perbandingan jumlah baris di $NAMA20"
  cat $HITUNG20 | sed 's/^/   /'
  asli=$(awk '$1=="asli"{print $2,$3,$4}' $HITUNG20)
  p1=$(awk '$1=="pulih-1"{print $2,$3,$4}' $HITUNG20)
  p2=$(awk '$1=="pulih-2"{print $2,$3,$4}' $HITUNG20)
  if [ -n "$p2" ] && [ "$p1" = "$p2" ] && [ "$p1" = "$asli" ]; then
    echo "   [OK   ] pulih-1 = pulih-2 = asli -> rule dan rute tidak dobel"
  else
    echo "   [RUSAK] jumlah berbeda (atau pemulihan belum 2x)"
  fi
  echo "-- daftar rute sekarang (cek tidak ada yang dobel):"; ip route show | sed 's/^/   /'
  dobel=$(ip route show | sort | uniq -d)
  [ -z "$dobel" ] && echo "   [OK   ] tidak ada rute dobel" || echo "   [RUSAK] rute dobel: $dobel"
}

test20() { # node berfungsi lagi: firewall soal 11/12 dan default route
  echo "== Uji soal 20: Magi-Casper berfungsi lagi"
  iptables -S | sed 's/^/   /'
  cek 192.222.4.57 "gateway Fuyutsuki (default route)"
  cek 8.8.8.8      "Seele (default route + NAT Gendou)"
  echo "-- layanan TCP 5000 tetap LISTEN:"; ss -ltn | grep -E 'State|:5000([[:space:]]|$)'
}

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  no7) no7 ;;
  show7) show7 ;;
  no11) no11 ;;
  test11) test11 ;;
  diag12) diag12 ;;
  no12) no12 ;;
  test12) test12 ;;
  test13) test13 ;;
  test17) test17 ;;
  test18) test18 ;;
  simpan20) simpan20 ;;
  hapus20) hapus20 ;;
  pulih20) pulih20 ;;
  cek20) cek20 ;;
  test20) test20 ;;
  *) echo "Pakai: sh /root/magi-casper_backup.sh {tmp|no6|paket|no7|show7|no11|test11|diag12|no12|test12|test13|test17|test18|simpan20|hapus20|pulih20|cek20|test20}" ;;
esac
