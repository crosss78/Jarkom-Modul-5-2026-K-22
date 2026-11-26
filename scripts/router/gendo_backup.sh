#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Router pusat: Gendou
#  File  : /root/gendo_backup.sh
#  Pakai : sh /root/gendo_backup.sh <tahap>
#  Tahap : no2 no3 no4 no5 all | test2 test3 test4 test5 | paket | diag10 no10 test10 simpan20 hapus20 pulih20 cek20 test20
# =====================================================================
#  Soal 5 meminta nama gendo.sh; K22 memakai gendo_backup.sh selama pengerjaan.

# ---------- PETA INTERFACE (cocokkan dengan label link di GNS3) ----------
IF_YUI=eth1         # link ke Yui         192.222.4.109/30   [label terlihat]
IF_HIKARI=eth2      # link ke Hikari      192.222.4.113/30   [label terlihat]
IF_ASUKA=eth3       # link ke Asuka       192.222.4.117/30   [label terlihat]
IF_KAJI=eth4        # link ke Kaji        192.222.4.121/30   [label terlihat]
IF_MISATO=eth5      # link ke Misato      192.222.4.125/30   [label terlihat]
IF_SHIGERU=eth6     # link ke Shigeru     192.222.4.129/30   [label terlihat]
IF_FUYUTSUKI=eth8   # link ke Fuyutsuki   192.222.4.133/30   [label terlihat]
IF_CMD=eth9         # Switch-Cmd          192.222.4.105/30   [label terlihat]
NAT_TEBAKAN=eth10   # ke NAT1 lewat DHCP [label terlihat: eth10 - nat0]

INTERNAL=192.222.0.0/16   # prefix IP kelompok K22 (jaringan internal)
USED="$IF_YUI $IF_HIKARI $IF_ASUKA $IF_KAJI $IF_MISATO $IF_SHIGERU $IF_FUYUTSUKI $IF_CMD"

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

# ---------- DHCP dari NAT1 ----------
tulis_udhcpc_script() { # dipakai kalau node memakai udhcpc (busybox)
  cat > /root/.udhcpc.sh <<'UDH'
#!/bin/sh
m2p() { c=0; for o in $(echo "$1" | tr . ' '); do
  case $o in 255) c=$((c+8));; 254) c=$((c+7));; 252) c=$((c+6));; 248) c=$((c+5));;
  240) c=$((c+4));; 224) c=$((c+3));; 192) c=$((c+2));; 128) c=$((c+1));; esac; done; echo $c; }
case "$1" in
  deconfig) ip addr flush dev "$interface"; ip link set dev "$interface" up ;;
  bound|renew)
    pfx=${mask:-$(m2p "$subnet")}
    ip addr flush dev "$interface"
    ip addr add "$ip/$pfx" dev "$interface"
    if [ -n "$router" ]; then set -- $router; ip route replace default via "$1" dev "$interface"; fi ;;
esac
exit 0
UDH
  chmod +x /root/.udhcpc.sh
}
dhcp_on() { # dhcp_on <iface> ; sukses kalau iface dapat IPv4
  ip link set dev "$1" up
  if command -v dhclient >/dev/null 2>&1; then
    timeout 15 dhclient -1 "$1" >/dev/null 2>&1
  else
    tulis_udhcpc_script
    U=$(command -v udhcpc)
    [ -z "$U" ] && command -v busybox >/dev/null 2>&1 && U="busybox udhcpc"
    [ -z "$U" ] && [ -x /gns3/bin/busybox ] && U="/gns3/bin/busybox udhcpc"
    [ -n "$U" ] && $U -i "$1" -n -q -t 3 -T 2 -s /root/.udhcpc.sh >/dev/null 2>&1
  fi
  ip -4 addr show dev "$1" | grep -q 'inet '
}
nat_up() { # cari interface yang terhubung ke NAT1 (yang dapat DHCP)
  if [ -f /root/.nat_if ] && ip -4 addr show dev "$(cat /root/.nat_if)" 2>/dev/null | grep -q 'inet '; then
    NAT_IF=$(cat /root/.nat_if); echo "   NAT1 sudah aktif di $NAT_IF"; return 0
  fi
  dicoba=""
  for c in $NAT_TEBAKAN $(ls /sys/class/net | grep '^eth'); do
    case " $USED $dicoba " in *" $c "*) continue ;; esac
    dicoba="$dicoba $c"
    [ -e "/sys/class/net/$c" ] || continue
    if ip -4 addr show dev "$c" | grep -q 'inet '; then   # sudah punya IP (mis. dari Edit network configuration)
      NAT_IF=$c; echo "$c" > /root/.nat_if
      echo "   NAT1 sudah aktif di $c: $(ip -4 -br addr show dev $c)"
      return 0
    fi
    echo "   mencoba DHCP di $c ..."
    if dhcp_on "$c"; then
      NAT_IF=$c; echo "$c" > /root/.nat_if
      echo "   NAT1 terhubung di $c: $(ip -4 -br addr show dev $c)"
      return 0
    fi
  done
  # Cadangan (seperti modul): kalau tidak ada DHCP client sama sekali, pakai IP statis
  # jaringan bawaan NAT GNS3 dan cari interface yang bisa ping 192.168.122.1.
  echo "  !! DHCP gagal di semua interface, mencoba IP statis 192.168.122.100/24 ..."
  for c in $dicoba; do
    [ -e "/sys/class/net/$c" ] || continue
    ip addr flush dev "$c"; ip addr add 192.168.122.100/24 dev "$c"; ip link set dev "$c" up
    if ping -c 2 -W 2 192.168.122.1 >/dev/null 2>&1; then
      ip route replace default via 192.168.122.1 dev "$c"
      NAT_IF=$c; echo "$c" > /root/.nat_if
      echo "   NAT1 di $c (IP statis cadangan, BUKAN DHCP - laporkan ke asisten kalau terjadi)"
      return 0
    fi
    ip addr flush dev "$c"
  done
  echo "  !! tidak ada interface yang terhubung ke NAT1"; return 1
}
nat_if() { NAT_IF=$(cat /root/.nat_if 2>/dev/null); [ -n "$NAT_IF" ] || { echo "  !! jalankan no2 dulu"; return 1; }; }
ipt_siap() { # pastikan iptables terpasang dan bisa dipakai
  command -v iptables >/dev/null 2>&1 || { echo "   memasang iptables ..."; pkg_install iptables; }
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
}

# ---------- SOAL 2 ----------
no2() {
  echo "== Soal 2: IP interface Gendou + IP forwarding + DHCP dari NAT1"
  forward_on
  setip $IF_YUI       192.222.4.109/30 "link ke Yui"
  setip $IF_HIKARI    192.222.4.113/30 "link ke Hikari"
  setip $IF_ASUKA     192.222.4.117/30 "link ke Asuka"
  setip $IF_KAJI      192.222.4.121/30 "link ke Kaji"
  setip $IF_MISATO    192.222.4.125/30 "link ke Misato"
  setip $IF_SHIGERU   192.222.4.129/30 "link ke Shigeru"
  setip $IF_FUYUTSUKI 192.222.4.133/30 "link ke Fuyutsuki"
  setip $IF_CMD       192.222.4.105/30 "gateway Switch-Cmd"
  nat_up
  buang_sisa $USED $NAT_IF
  dns_on
  sisa_iface
  echo; ip -br a
}

# ---------- SOAL 3 ----------
no3() {
  echo "== Soal 3: rute statis Gendou (default route ke NAT1 berasal dari DHCP)"
  ip route show default | grep -q default || echo "  !! default route ke NAT1 belum ada, jalankan no2"
  # cabang Yui (next-hop 192.222.4.110)
  rt 192.222.0.0/23    192.222.4.110 "Switch-Quarters"
  rt 192.222.3.0/25    192.222.4.110 "Switch-Hangar"
  rt 192.222.4.0/27    192.222.4.110 "Switch-Garden"
  rt 192.222.4.32/28   192.222.4.110 "Switch-Dock"
  rt 192.222.4.140/30  192.222.4.110 "link Yui-Mari"
  rt 192.222.4.144/29  192.222.4.110 "RINGKASAN link Yui-Rei 4.144/30 + Yui-Shinji 4.148/30"
  # cabang Hikari (next-hop 192.222.4.114)
  rt 192.222.2.0/24    192.222.4.114 "Switch-Comm"
  rt 192.222.3.224/27  192.222.4.114 "Switch-Relay"
  rt 192.222.4.152/30  192.222.4.114 "link Hikari-Kaworu"
  # cabang Asuka (next-hop 192.222.4.118)
  rt 192.222.3.128/26  192.222.4.118 "Switch-Bunker"
  rt 192.222.4.48/29   192.222.4.118 "Switch-Lab"
  rt 192.222.4.96/30   192.222.4.118 "Switch-Archive"
  rt 192.222.4.156/30  192.222.4.118 "link Asuka-Kensuke"
  rt 192.222.4.160/30  192.222.4.118 "link Asuka-Ritsuko"
  # cabang Kaji (next-hop 192.222.4.122)
  rt 192.222.4.100/30  192.222.4.122 "Switch-Intel"
  # cabang Misato (next-hop 192.222.4.126)
  rt 192.222.4.64/29   192.222.4.126 "Switch-Cage"
  # cabang Shigeru (next-hop 192.222.4.130)
  rt 192.222.4.80/28   192.222.4.130 "RINGKASAN Switch-Monolith 4.80/29 + Switch-Radar 4.88/29"
  rt 192.222.4.168/30  192.222.4.130 "link Shigeru-Makoto"
  # cabang Fuyutsuki (next-hop 192.222.4.134)
  rt 192.222.4.56/29   192.222.4.134 "Switch-Terminal"
  rt 192.222.3.192/27  192.222.4.134 "Switch-Medic"
  rt 192.222.4.72/29   192.222.4.134 "Switch-Dogma"
  rt 192.222.4.136/30  192.222.4.134 "link Fuyutsuki-Toji"
  rt 192.222.4.164/30  192.222.4.134 "link Fuyutsuki-Maya"
  echo; ip route
}

# ---------- SOAL 4 ----------
no4() {
  echo "== Soal 4: NAT ke internet lewat NAT1"
  nat_if || return 1
  dns_on
  ipt_siap || return 1
  # MASQUERADE: alamat sumber diganti IP NAT1 yang sedang dipakai -> aman kalau IP NAT1 berganti.
  # -s INTERNAL : hanya prefix internal yang diterjemahkan.
  # -o NAT_IF   : hanya yang keluar ke NAT1; traffic antar-LAN tetap membawa IP asli.
  iptables -t nat -C POSTROUTING -s $INTERNAL -o $NAT_IF -j MASQUERADE 2>/dev/null \
    || iptables -t nat -A POSTROUTING -s $INTERNAL -o $NAT_IF -j MASQUERADE
  echo; iptables -t nat -S POSTROUTING
}

# ---------- SOAL 5 ----------
no5() {
  echo "== Soal 5: kunci pintu NAT1 (policy INPUT dan FORWARD = DROP)"
  nat_if || return 1
  ipt_siap || return 1
  no4 >/dev/null                      # soal 4 tetap jalan
  iptables -P INPUT ACCEPT            # buka dulu supaya tidak terkunci saat menyusun ulang
  iptables -P FORWARD ACCEPT
  iptables -F INPUT
  iptables -F FORWARD
  # --- INPUT (paket untuk Gendou sendiri) ---
  iptables -A INPUT -i lo -j ACCEPT                                              # loopback
  iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT        # (a) balasan
  iptables -A INPUT -i $NAT_IF -p udp --sport 67 --dport 68 -j ACCEPT          # DHCP dari NAT1
  iptables -A INPUT ! -i $NAT_IF -s $INTERNAL -j ACCEPT                         # (d) internal -> Gendou
  # --- FORWARD (paket yang lewat Gendou) ---
  iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT      # (a) balasan
  iptables -A FORWARD ! -i $NAT_IF -s $INTERNAL -o $NAT_IF -j ACCEPT            # (b) internal -> internet
  iptables -A FORWARD ! -i $NAT_IF ! -o $NAT_IF -s $INTERNAL -d $INTERNAL -j ACCEPT  # (c) antar-LAN
  # policy terakhir: semua yang tidak disebut (termasuk koneksi baru dari NAT1) dibuang
  iptables -P INPUT DROP
  iptables -P FORWARD DROP
  echo; iptables -S
}

# ---------- UJI ----------
test2() {
  echo "== Uji soal 2 di Gendou"
  ip -br a
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  cek 192.222.4.110 "link Gendou-Yui (ujung Yui)"
  cek 192.222.4.114 "link Gendou-Hikari (ujung Hikari)"
  cek 192.222.4.118 "link Gendou-Asuka (ujung Asuka)"
  cek 192.222.4.122 "link Gendou-Kaji (ujung Kaji)"
  cek 192.222.4.126 "link Gendou-Misato (ujung Misato)"
  cek 192.222.4.130 "link Gendou-Shigeru (ujung Shigeru)"
  cek 192.222.4.134 "link Gendou-Fuyutsuki (ujung Fuyutsuki)"
}
test3() {
  echo "== Uji tambahan soal 3 di Gendou: semua gateway LAN dan ujung link terjauh"
  ip route
  cek 192.222.0.1     "gateway Quarters (Rei)"
  cek 192.222.2.1     "gateway Comm (Hikari)"
  cek 192.222.3.1     "gateway Hangar (Yui)"
  cek 192.222.3.129   "gateway Bunker (Kensuke)"
  cek 192.222.3.193   "gateway Medic (Maya)"
  cek 192.222.3.225   "gateway Relay (Kaworu)"
  cek 192.222.4.1     "gateway Garden (Shinji)"
  cek 192.222.4.33    "gateway Dock (Mari)"
  cek 192.222.4.49    "gateway Lab (Ritsuko)"
  cek 192.222.4.57    "gateway Terminal (Fuyutsuki)"
  cek 192.222.4.65    "gateway Cage (Misato)"
  cek 192.222.4.73    "gateway Dogma (Toji)"
  cek 192.222.4.81    "gateway Monolith (Shigeru)"
  cek 192.222.4.89    "gateway Radar (Makoto)"
  cek 192.222.4.97    "gateway Archive (Asuka)"
  cek 192.222.4.101   "gateway Intel (Kaji)"
  cek 192.222.4.142   "ujung link Mari"
  cek 192.222.4.146   "ujung link Rei"
  cek 192.222.4.150   "ujung link Shinji"
  cek 192.222.4.154   "ujung link Kaworu"
  cek 192.222.4.158   "ujung link Kensuke"
  cek 192.222.4.162   "ujung link Ritsuko"
  cek 192.222.4.170   "ujung link Makoto"
  cek 192.222.4.166   "ujung link Maya"
  cek 192.222.4.138   "ujung link Toji"
}
test4() {
  echo "== Uji soal 4 di Gendou: counter rule NAT"
  nat_if && echo "   NAT1 di $NAT_IF: $(ip -4 -br addr show dev $NAT_IF)"
  iptables -t nat -L POSTROUTING -n -v --line-numbers
}
test5() {
  echo "== Uji soal 5 di Gendou"
  iptables -S
  echo; iptables -L -n -v --line-numbers
}
paket() { dns_on; ipt_siap && iptables --version; }

# =========================== SOAL 10 ===========================
diag10() { # MASQUERADE harus berlaku untuk semua prefix internal, tanpa pengecualian
  echo "== Diagnosis soal 10 di Gendou"
  nat_if || return 1
  iptables -t nat -L POSTROUTING -n -v --line-numbers
  echo; iptables -L FORWARD -n -v | head -n 1
  bad=$(iptables -t nat -S POSTROUTING | grep -E -- '-j (RETURN|ACCEPT)')
  if [ -n "$bad" ]; then
    echo "  [RUSAK] ada pengecualian di depan MASQUERADE; traffic yang cocok keluar TANPA diterjemahkan:"
    echo "$bad" | sed 's/^/            /'
  else
    echo "  [OK   ] tidak ada pengecualian di nat POSTROUTING"
  fi
  if iptables -t nat -C POSTROUTING -s $INTERNAL -o $NAT_IF -j MASQUERADE 2>/dev/null; then
    echo "  [OK   ] MASQUERADE -s $INTERNAL -o $NAT_IF ada"
  else
    echo "  [RUSAK] MASQUERADE untuk prefix internal hilang"
  fi
}

no10() { # hapus pengecualian, pastikan MASQUERADE soal 4 ada
  echo "== Soal 10: perbaikan NAT di Gendou"
  nat_if || return 1
  iptables -t nat -S POSTROUTING | grep -E -- '-j (RETURN|ACCEPT)' | sed 's/^-A/-D/' | while read -r r; do
    iptables -t nat $r && echo "   hapus: iptables -t nat $r"
  done
  no4 >/dev/null
  echo; diag10
}

test10() {
  echo "== Uji soal 10 di Gendou: counter NAT dan FORWARD"
  iptables -t nat -L POSTROUTING -n -v --line-numbers
  echo; iptables -L FORWARD -n -v --line-numbers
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

test20() { # node berfungsi lagi: NAT, firewall, dan rute ke semua cabang
  echo "== Uji soal 20: Gendou berfungsi lagi"
  nat_if || return 1
  iptables -t nat -S POSTROUTING | grep MASQUERADE | sed 's/^/   NAT     : /'
  echo "   FORWARD : policy $(iptables -S FORWARD | head -n 1 | awk '{print $3}'), $(iptables -S FORWARD | grep -c '^-A') rule"
  cek 8.8.8.8      "Seele (internet lewat $NAT_IF)"
  cek 192.222.4.74 "Lilith (rute ke Fuyutsuki/Toji)"
  cek 192.222.4.66 "Unit-01 (rute ke Misato)"
  cek 192.222.3.195 "Pen-Pen (rute ke Kaji)"
  cek 192.222.4.90 "Radar-Array (rute ringkasan via Shigeru)"
}

# ---------- pilih tahap ----------
case "$1" in
  no2) no2 ;;
  no3) no3 ;;
  no4) no4 ;;
  no5) no5 ;;
  all) no2; no3; no4; no5 ;;
  test2) test2 ;;
  test3) test3 ;;
  test4) test4 ;;
  test5) test5 ;;
  paket) paket ;;
  diag10) diag10 ;;
  no10) no10 ;;
  test10) test10 ;;
  simpan20) simpan20 ;;
  hapus20) hapus20 ;;
  pulih20) pulih20 ;;
  cek20) cek20 ;;
  test20) test20 ;;
  *) echo "Pakai: sh /root/gendo_backup.sh {no2|no3|no4|no5|all|test2|test3|test4|test5|paket|diag10|no10|test10|simpan20|hapus20|pulih20|cek20|test20}" ;;
esac
