#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Tokyo3-Core
#  File  : /root/tokyo3-core_backup.sh
#  Pakai : sh /root/tokyo3-core_backup.sh <tahap>
#  Tahap : tmp no6 paket no8 | no15 reset15 test15 no16 reset16 test16
# =====================================================================

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.4.106
PREFIX=30
MASK=255.255.255.252
GW=192.222.4.105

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

layani() { # layani <port> <jawaban> : server TCP yang terus hidup
  henti $1
  Q=""; nc -h 2>&1 | grep -q 'quit after EOF' && Q="-q 1"   # tutup koneksi setelah jawaban terkirim
  nohup sh -c ": PORT-$1; while true; do echo '$2' | nc -l -p $1 $Q >/dev/null 2>&1 || sleep 1; done" >/dev/null 2>&1 &
  echo $! > /root/.nc-$1.pid
  echo "   TCP $1 menjawab: $2"
}

no8() {
  echo "== Soal 8: layanan normal $(hostname)"
  nc_traditional || return 1
  layani 80 "Welcome to $(hostname)"
  layani 8080 "syifa imutz"
  sleep 1; ss -ltn 2>/dev/null || netstat -ltn
}

# =========================== SOAL 15 ===========================
BATAS15="5/second"   # L = 5 ping per detik (glosarium)
BURST15=5            # boleh 5 ping sekaligus, setelah itu 5 per detik

no15() { # batasi ping MASUK ke Tokyo3-Core: maksimal 5/detik, kelebihannya dibuang
  echo "== Soal 15: batas ping Tokyo3-Core ($BATAS15, burst $BURST15)"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -N BANJIR15 2>/dev/null || iptables -F BANJIR15
  iptables -A BANJIR15 -m limit --limit $BATAS15 --limit-burst $BURST15 -j ACCEPT   # di bawah batas: dijawab
  iptables -A BANJIR15 -j DROP                                                       # kelebihannya: dibuang
  while iptables -D INPUT -p icmp --icmp-type echo-request -j BANJIR15 2>/dev/null; do :; done
  iptables -I INPUT 1 -p icmp --icmp-type echo-request -j BANJIR15   # urutan 1: tidak didahului ACCEPT lain
  echo; iptables -S
}

reset15() { # nolkan counter sebelum pengujian
  iptables -Z INPUT; iptables -Z BANJIR15; echo "   counter INPUT dan BANJIR15 di-nol-kan"
  iptables -L BANJIR15 -n -v --line-numbers
}

test15() {
  echo "== Uji soal 15 di Tokyo3-Core"
  echo "-- counter (DROP = ping yang dibuang karena melebihi batas):"
  iptables -L INPUT -n -v --line-numbers | head -n 3
  echo; iptables -L BANJIR15 -n -v --line-numbers
  echo; echo "-- ping MILIK Tokyo3-Core sendiri tidak dibatasi: ping rapat ke Lilith"
  ping -i 0.1 -c 30 -q 192.222.4.74
  echo; echo "-- counter setelah ping milik sendiri (harus tidak berubah):"
  iptables -L BANJIR15 -n -v --line-numbers
}

# =========================== SOAL 16 ===========================
PENCURI16=192.222.4.51        # Dummy-Plug (Switch-Lab)
PORT16="22,23,3306"           # port sensitif

no16() { # catat (SCAN-NERV:) lalu tolak seketika koneksi TCP Dummy-Plug ke port sensitif
  echo "== Soal 16: jebakan pencuri di Tokyo3-Core (Dummy-Plug -> TCP $PORT16)"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -N SCAN16 2>/dev/null || iptables -F SCAN16
  iptables -A SCAN16 -j LOG --log-prefix "SCAN-NERV: "                 # 1) catat dulu
  iptables -A SCAN16 -p tcp -j REJECT --reject-with tcp-reset          # 2) lalu banting pintunya (RST)
  while iptables -D INPUT -s $PENCURI16 -p tcp --syn -m multiport --dports $PORT16 -j SCAN16 2>/dev/null; do :; done
  iptables -I INPUT 1 -s $PENCURI16 -p tcp --syn -m multiport --dports $PORT16 -j SCAN16   # --syn: 1 catatan per koneksi
  echo; iptables -S
}

reset16() { iptables -Z SCAN16; echo "   counter SCAN16 di-nol-kan"; iptables -L SCAN16 -n -v --line-numbers; }

test16() {
  echo "== Uji soal 16 di Tokyo3-Core: counter pencatatan dan penolakan"
  iptables -L INPUT -n -v --line-numbers | head -n 4
  echo; iptables -L SCAN16 -n -v --line-numbers
  echo; echo "-- log kernel (sering tidak terlihat di container):"
  dmesg 2>/dev/null | grep 'SCAN-NERV:' | tail -n 3 || true
  dmesg >/dev/null 2>&1 || echo "   dmesg tidak bisa dibaca di container ini -> bukti memakai counter rule LOG di atas"
}

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  no8) no8 ;;
  no15) no15 ;;
  reset15) reset15 ;;
  test15) test15 ;;
  no16) no16 ;;
  reset16) reset16 ;;
  test16) test16 ;;
  *) echo "Pakai: sh /root/tokyo3-core_backup.sh {tmp|no6|paket|no8|no15|reset15|test15|no16|reset16|test16}" ;;
esac
