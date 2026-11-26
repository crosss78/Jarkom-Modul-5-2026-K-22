#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Router: Shigeru
#  File  : /root/shigeru_backup.sh
#  Pakai : sh /root/shigeru_backup.sh <tahap>
#  Tahap : no2 no3 all | test2 | paket (persiapan soal berikutnya) | diag9 no9 no18 test18 no19 test19 simpan20 hapus20 pulih20 cek20 test20
# =====================================================================

# ---------- PETA INTERFACE (cocokkan dengan label link di GNS3) ----------
IF_UP=eth1        # link ke Gendou             192.222.4.130/30   [label terlihat]
IF_MONOLITH=eth2  # gateway Switch-Monolith    192.222.4.81/29    [label terlihat]
IF_MAKOTO=eth0    # link ke Makoto             192.222.4.169/30   [label terlihat]
PARENT_IP=192.222.4.129   # IP Gendou di link ini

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

forward_on() { # soal 2: aktifkan IP forwarding
  sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || echo 1 > /proc/sys/net/ipv4/ip_forward
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
}
rt() { # rt <network/prefix> <next-hop> <keterangan>   (replace = aman dijalankan ulang)
  ip route replace "$1" via "$2" && echo "   $1 via $2  ($3)"
}
buang_sisa() { # buang_sisa <iface dipakai...> : hapus IPv4 lama di interface lain (sisa run sebelumnya)
  for i in $(ls /sys/class/net | grep '^eth'); do
    case " $* " in *" $i "*) continue ;; esac
    if ip -4 addr show dev "$i" | grep -q 'inet '; then
      ip -4 addr flush dev "$i"; echo "   (bersih) IP lama di $i dihapus"
    fi
  done
}
sisa_iface() { # interface yang ada tapi tidak diberi IP (petunjuk kalau kabel tertukar)
  for i in $(ls /sys/class/net | grep '^eth'); do
    ip -4 addr show dev "$i" | grep -q 'inet ' || echo "   (info) $i ada tapi tidak diberi IP"
  done
}

no2() {
  echo "== Soal 2: IP interface Shigeru + IP forwarding"
  forward_on
  setip $IF_UP 192.222.4.130/30 "link ke Gendou"
  setip $IF_MONOLITH 192.222.4.81/29 "gateway Switch-Monolith"
  setip $IF_MAKOTO 192.222.4.169/30 "link ke Makoto"
  dns_on
  if ping -c 2 -W 2 $PARENT_IP >/dev/null 2>&1; then
    echo "   uplink OK: ping ke Gendou ($PARENT_IP) berhasil"
  else
    echo "  !! ping ke Gendou ($PARENT_IP) gagal. Pastikan Gendou sudah no2, lalu cek IF_UP."
  fi
  buang_sisa $IF_UP $IF_MONOLITH $IF_MAKOTO
  sisa_iface
  echo; ip -br a
}

no3() {
  echo "== Soal 3: rute statis Shigeru (1 default ke atas + subnet di bawahnya)"
  ip route replace default via $PARENT_IP && echo "   default via $PARENT_IP  (ke Gendou)"
  rt 192.222.4.88/29 192.222.4.170 "Switch-Radar lewat Makoto"
  echo; ip route
}

test2() {
  echo "== Uji soal 2 di Shigeru"
  ip -br a
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  cek $PARENT_IP "link Gendou-Shigeru (ujung Gendou)"
  cek 192.222.4.170 "link Shigeru-Makoto"
}

paket() { dns_on; pkg_install iptables; ipt_fix; iptables --version; }

# =========================== SOAL 9 ===========================
diag9() { # periksa penyebab umum jalur rusak, cetak [OK] / [RUSAK]
  rusak=0
  echo "== Diagnosis soal 9 di Shigeru"
  f=$(cat /proc/sys/net/ipv4/ip_forward)
  if [ "$f" = 1 ]; then echo "  [OK   ] ip_forward = 1"
  else echo "  [RUSAK] ip_forward = $f -> Shigeru tidak meneruskan paket antar-interface"; rusak=1; fi
  d=$(ip route show default)
  case "$d" in
    *"via $PARENT_IP "*) echo "  [OK   ] $d" ;;
    *) echo "  [RUSAK] default route: '${d:-tidak ada}' (seharusnya via $PARENT_IP dev $IF_UP, ke Gendou)"; rusak=1 ;;
  esac
  for t in blackhole unreachable prohibit throw; do
    ip route show type $t | while read -r l; do
      [ -n "$l" ] && echo "  [RUSAK] rute khusus di tabel main: $l  (paket ke subnet ini dibuang)"
    done
    [ -n "$(ip route show type $t)" ] && rusak=1
  done
  aturan=$(ip rule show | grep -vE '^(0|32766|32767):')
  if [ -n "$aturan" ]; then
    echo "  [RUSAK] ada policy routing tambahan (ip rule) selain aturan bawaan:"
    echo "$aturan" | sed 's/^/            /'
    for t in $(echo "$aturan" | grep -o 'lookup [^ ]*' | awk '{print $2}' | sort -u); do
      echo "            isi table $t: $(ip route show table $t | tr '\n' ' ')"
    done
    rusak=1
  else
    echo "  [OK   ] ip rule hanya berisi aturan bawaan (local, main, default)"
  fi
  if ip route show | grep -q '^192.222.4.88/29 via 192.222.4.170'; then
    echo "  [OK   ] rute Switch-Radar 192.222.4.88/29 via Makoto ada"
  else
    echo "  [RUSAK] rute 192.222.4.88/29 via 192.222.4.170 (Switch-Radar) hilang"; rusak=1
  fi
  echo "-- simulasi keputusan routing (ip route get):"
  echo "   Shigeru  -> Lilith  : $(ip route get 192.222.4.74 2>&1 | head -n 1)"
  echo "   Armisael -> Lilith  : $(ip route get 192.222.4.74 from 192.222.4.83 iif $IF_MONOLITH 2>&1 | head -n 1)"
  echo "   Shigeru  -> 8.8.8.8 : $(ip route get 8.8.8.8 2>&1 | head -n 1)"
  if [ $rusak = 0 ]; then echo "== Semua pemeriksaan OK"; else echo "== Ditemukan kerusakan (lihat baris [RUSAK])"; fi
}

no9() { # perbaiki semua penyebab, lalu diagnosis ulang
  echo "== Soal 9: perbaikan jalur di Shigeru"
  echo 1 > /proc/sys/net/ipv4/ip_forward && echo "   ip_forward = 1"
  ip route replace default via $PARENT_IP dev $IF_UP && echo "   default via $PARENT_IP dev $IF_UP (ke Gendou)"
  for t in blackhole unreachable prohibit throw; do
    ip route show type $t | while read -r tipe net rest; do
      [ -n "$net" ] && ip route del $tipe $net && echo "   hapus rute: $tipe $net"
    done
  done
  ip rule show | grep -vE '^(0|32766|32767):' | while read -r l; do
    p=${l%%:*}
    t=$(echo "$l" | grep -o 'lookup [^ ]*' | awk '{print $2}')
    ip rule del priority $p && echo "   hapus ip rule: $l"
    case "$t" in ''|main|local|default) ;; *) ip route flush table $t 2>/dev/null && echo "   kosongkan table $t" ;; esac
  done
  rt 192.222.4.88/29 192.222.4.170 "Switch-Radar lewat Makoto (soal 3)"
  echo; diag9
}

# =========================== SOAL 18 ===========================
TERMINAL18=192.222.4.56/29   # satu-satunya pengecualian: ping dari subnet Terminal

no18() { # gerbang zona Monolith + Radar: yang datang dari sisi Gendou ($IF_UP) tidak boleh MEMULAI koneksi
  echo "== Soal 18: gerbang Monolith dan Radar di Shigeru (arah masuk: $IF_UP, sisi Gendou)"
  command -v iptables >/dev/null || paket >/dev/null
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -N GERBANG18 2>/dev/null || iptables -F GERBANG18
  iptables -A GERBANG18 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT            # balasan untuk koneksi dari dalam zona
  iptables -A GERBANG18 -s $TERMINAL18 -p icmp --icmp-type echo-request -j ACCEPT        # pengecualian: ping dari Terminal
  iptables -A GERBANG18 -j DROP                                                          # sisanya: koneksi baru dari luar ditolak
  while iptables -D FORWARD -i $IF_UP -j GERBANG18 2>/dev/null; do :; done
  iptables -I FORWARD 1 -i $IF_UP -j GERBANG18    # berdasarkan ARAH datang, tanpa menulis subnet luar satu per satu
  echo; iptables -S
}

test18() {
  echo "== Uji soal 18 di Shigeru: counter gerbang"
  iptables -L FORWARD -n -v --line-numbers | head -n 3
  echo; iptables -L GERBANG18 -n -v --line-numbers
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
  for c in INPUT FORWARD OUTPUT; do
    while iptables -D $c -j ISOLASI19 2>/dev/null; do :; done
    iptables -I $c 1 -j ISOLASI19                     # urutan 1: sebelum rule lain (termasuk soal 18)
  done
  echo; iptables -S
}

test19() {
  echo "== Uji soal 19 di $(hostname): counter isolasi"
  for c in INPUT FORWARD OUTPUT; do iptables -L $c -n -v --line-numbers | head -n 3; echo; done
  iptables -L ISOLASI19 -n -v --line-numbers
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

test20() { # node berfungsi lagi: rute dan firewall soal 18/19
  echo "== Uji soal 20: Shigeru berfungsi lagi"
  iptables -S | grep -E '^-A (INPUT|FORWARD|OUTPUT) ' | sed 's/^/   /'
  cek 192.222.4.129 "Gendou (default route)"
  cek 8.8.8.8       "Seele (default route + NAT Gendou)"
  cek 192.222.4.90  "Radar-Array (rute 4.88/29 via Makoto)"
  cek 192.222.4.82  "Zeruel (Switch-Monolith)"
}

# ---------- pilih tahap ----------
case "$1" in
  no2) no2 ;;
  no3) no3 ;;
  all) no2; no3 ;;
  test2) test2 ;;
  paket) paket ;;
  diag9) diag9 ;;
  no9) no9 ;;
  no18) no18 ;;
  test18) test18 ;;
  no19) no19 ;;
  test19) test19 ;;
  simpan20) simpan20 ;;
  hapus20) hapus20 ;;
  pulih20) pulih20 ;;
  cek20) cek20 ;;
  test20) test20 ;;
  *) echo "Pakai: sh /root/shigeru_backup.sh {no2|no3|all|test2|paket|diag9|no9|no18|test18|no19|test19|simpan20|hapus20|pulih20|cek20|test20}" ;;
esac
