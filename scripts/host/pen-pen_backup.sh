#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Host: Pen-Pen
#  File  : /root/pen-pen_backup.sh
#  Pakai : sh /root/pen-pen_backup.sh <tahap>
#  Tahap : tmp no6 paket no8 | no14 jadwal14 test14 dengar17 show17
# =====================================================================

# ---------- SOAL 14: JADWAL KUNJUNGAN PEN-PEN (dalam WIB, format HH:MM) ----------
# Ubah lewat: sh /root/pen-pen_backup.sh jadwal14 PILOT_START=HH:MM ...   (atau edit baris di bawah)
# Script mengubahnya sendiri ke UTC (WIB - 7 jam), karena iptables -m time membaca jam UTC.
PILOT_START="08:00"
PILOT_STOP="16:00"
PILOT_DAYS="Mon,Tue,Wed,Thu,Fri"
STAF_START="17:00"
STAF_STOP="23:00"

# ---------- ALAMAT (sesuai Tabel VLSM K22) ----------
IFC=eth0          # sesuai label kabel di topologi
IP=192.222.3.195
PREFIX=27
MASK=255.255.255.224
GW=192.222.3.193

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
  sleep 1; ss -ltn 2>/dev/null || netstat -ltn
}

# =========================== SOAL 14 ===========================
# Kategori node (glosarium). "Lainnya" tidak dibatasi.
PILOT14="192.222.4.66 192.222.4.67 192.222.4.68 192.222.3.130"   # Unit-01 Unit-02 Unit-00 Sachiel
STAF14="192.222.4.74 192.222.4.75"                                # Lilith Adam
DUMMY14="192.222.4.50 192.222.4.51 192.222.4.102"                 # Entry-Plug Dummy-Plug Spy

jendela() { # jendela <mulai WIB> <selesai WIB> <hari|-> : cetak "mulaiUTC selesaiUTC hari" (1 atau 2 baris)
  awk -v s="$1" -v e="$2" -v d="$3" '
    function dt(t,  a) { split(t, a, ":"); return (a[1] * 60 + a[2]) * 60 }
    function hms(x)    { return sprintf("%02d:%02d:%02d", int(x / 3600), int(x % 3600 / 60), x % 60) }
    function mundur(d,  n, a, i, o, p) {   # hari UTC = hari WIB - 1 kalau jamnya mundur lewat tengah malam
      if (d == "-") return d
      split("Sun Mon Tue Wed Thu Fri Sat", p, " ")
      n = split(d, a, ","); o = ""
      for (i = 1; i <= n; i++) { for (k = 1; k <= 7; k++) if (p[k] == a[i]) o = o (o == "" ? "" : ",") p[k == 1 ? 7 : k - 1] }
      return o
    }
    BEGIN {
      S = dt(s) - 25200; E = dt(e) - 1 - 25200        # WIB = UTC+7; batas akhir dibuat eksklusif (-1 detik)
      if (S >= 0)      print hms(S), hms(E), d
      else if (E < 0)  print hms(S + 86400), hms(E + 86400), mundur(d)
      else { print hms(S + 86400), "23:59:59", mundur(d); print "00:00:00", hms(E), d }
    }'
}

izin_jadwal() { # izin_jadwal <ip> <mulai> <selesai> <hari|-> : ACCEPT di dalam jadwal, sisanya ditolak
  jendela "$2" "$3" "$4" | while read -r a b h; do
    if [ "$h" = "-" ]; then
      iptables -A JADWAL14 -s $1 -m time --timestart $a --timestop $b -j ACCEPT
    else
      iptables -A JADWAL14 -s $1 -m time --timestart $a --timestop $b --weekdays $h -j ACCEPT
    fi
  done
  iptables -A JADWAL14 -s $1 -j TOLAK14
}

no14() { # jadwal kunjungan Pen-Pen untuk ping dan TCP 80
  echo "== Soal 14: jadwal kunjungan Pen-Pen"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  echo "   Pilot : $PILOT_START-$PILOT_STOP WIB ($PILOT_DAYS) -> UTC: $(jendela $PILOT_START $PILOT_STOP $PILOT_DAYS | tr '\n' ' ')"
  echo "   Staf  : $STAF_START-$STAF_STOP WIB (setiap hari)   -> UTC: $(jendela $STAF_START $STAF_STOP - | tr '\n' ' ')"
  echo "   Dummy : selalu ditolak | Lainnya: bebas"
  for c in TOLAK14 JADWAL14; do iptables -N $c 2>/dev/null || iptables -F $c; done
  iptables -A TOLAK14 -p tcp -j REJECT --reject-with tcp-reset              # TCP 80: ditolak seketika
  iptables -A TOLAK14 -j REJECT --reject-with icmp-admin-prohibited         # ping: "Packet filtered"
  for ip in $DUMMY14; do iptables -A JADWAL14 -s $ip -j TOLAK14; done       # Terduga Dummy: tidak pernah
  for ip in $PILOT14; do izin_jadwal $ip $PILOT_START $PILOT_STOP $PILOT_DAYS; done
  for ip in $STAF14;  do izin_jadwal $ip $STAF_START $STAF_STOP -; done
  iptables -A JADWAL14 -j RETURN                                            # Lainnya: tanpa batasan
  while iptables -D INPUT -p icmp --icmp-type echo-request -j JADWAL14 2>/dev/null; do :; done
  while iptables -D INPUT -p tcp --dport 80 -j JADWAL14 2>/dev/null; do :; done
  iptables -I INPUT 1 -p icmp --icmp-type echo-request -j JADWAL14          # hanya ping MASUK ke Pen-Pen
  iptables -I INPUT 2 -p tcp --dport 80 -j JADWAL14                         # dan TCP 80 MASUK ke Pen-Pen
  echo; iptables -S
}

jadwal14() { # jadwal14 NAMA=NILAI ... | asli : ubah variabel jadwal di awal script, lalu pasang ulang no14
  if [ "$1" = asli ]; then
    set -- PILOT_START=08:00 PILOT_STOP=16:00 PILOT_DAYS=Mon,Tue,Wed,Thu,Fri STAF_START=17:00 STAF_STOP=23:00
  fi
  for kv in "$@"; do
    k=${kv%%=*}; v=${kv#*=}
    case $k in
      PILOT_START|PILOT_STOP|PILOT_DAYS|STAF_START|STAF_STOP)
        sed -i "s/^$k=.*/$k=\"$v\"/" "$0" && echo "   $k=\"$v\"" ;;
      *) echo "  !! variabel tidak dikenal: $k" ;;
    esac
  done
  echo "-- isi variabel di awal script sekarang:"
  grep -E '^(PILOT|STAF)_(START|STOP|DAYS)=' "$0" | sed 's/^/   /'
  echo; sh "$0" no14
}

test14() {
  echo "== Uji soal 14 di Pen-Pen"
  echo "   jam sekarang: $(TZ=WIB-7 date '+%a %H:%M:%S') WIB = $(date -u '+%a %H:%M:%S') UTC"
  grep -E '^(PILOT|STAF)_(START|STOP|DAYS)=' "$0" | sed 's/^/   /'
  echo; iptables -L INPUT -n -v --line-numbers | head -n 4
  echo; iptables -L JADWAL14 -n -v --line-numbers
}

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

# ---------- pilih tahap ----------
case "$1" in
  tmp) tmp ;;
  no6) no6 ;;
  paket) paket ;;
  no8) no8 ;;
  no14) no14 ;;
  jadwal14) shift; jadwal14 "$@" ;;
  test14) test14 ;;
  dengar17) dengar17 ;;
  show17) show17 ;;
  *) echo "Pakai: sh /root/pen-pen_backup.sh {tmp|no6|paket|no8|no14|jadwal14|test14|dengar17|show17}" ;;
esac
