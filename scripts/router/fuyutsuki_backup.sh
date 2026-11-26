#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Router: Fuyutsuki
#  File  : /root/fuyutsuki_backup.sh
#  Pakai : sh /root/fuyutsuki_backup.sh <tahap>
#  Tahap : no2 no3 all | test2 | paket (persiapan soal berikutnya) | no17 test17
# =====================================================================

# ---------- PETA INTERFACE (cocokkan dengan label link di GNS3) ----------
IF_UP=eth1        # link ke Gendou             192.222.4.134/30   [label terlihat]
IF_TERMINAL=eth0  # gateway Switch-Terminal    192.222.4.57/29    [label terlihat]
IF_MAYA=eth2      # link ke Maya               192.222.4.165/30   [label terlihat]
IF_TOJI=eth3      # link ke Toji               192.222.4.137/30   [label terlihat]
PARENT_IP=192.222.4.133   # IP Gendou di link ini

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
  echo "== Soal 2: IP interface Fuyutsuki + IP forwarding"
  forward_on
  setip $IF_UP 192.222.4.134/30 "link ke Gendou"
  setip $IF_TERMINAL 192.222.4.57/29 "gateway Switch-Terminal"
  setip $IF_MAYA 192.222.4.165/30 "link ke Maya"
  setip $IF_TOJI 192.222.4.137/30 "link ke Toji"
  dns_on
  if ping -c 2 -W 2 $PARENT_IP >/dev/null 2>&1; then
    echo "   uplink OK: ping ke Gendou ($PARENT_IP) berhasil"
  else
    echo "  !! ping ke Gendou ($PARENT_IP) gagal. Pastikan Gendou sudah no2, lalu cek IF_UP."
  fi
  buang_sisa $IF_UP $IF_TERMINAL $IF_MAYA $IF_TOJI
  sisa_iface
  echo; ip -br a
}

no3() {
  echo "== Soal 3: rute statis Fuyutsuki (1 default ke atas + subnet di bawahnya)"
  ip route replace default via $PARENT_IP && echo "   default via $PARENT_IP  (ke Gendou)"
  rt 192.222.3.192/27 192.222.4.166 "Switch-Medic lewat Maya"
  rt 192.222.4.72/29 192.222.4.138 "Switch-Dogma lewat Toji"
  echo; ip route
}

test2() {
  echo "== Uji soal 2 di Fuyutsuki"
  ip -br a
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  cek $PARENT_IP "link Gendou-Fuyutsuki (ujung Gendou)"
  cek 192.222.4.166 "link Fuyutsuki-Maya"
  cek 192.222.4.138 "link Fuyutsuki-Toji"
}

paket() { dns_on; pkg_install iptables conntrack; ipt_fix; iptables --version; }

# =========================== SOAL 17 ===========================
CASPER17=192.222.4.58     # Magi-Casper
ZERUEL17=192.222.4.82     # tujuan yang dituju Casper
PENPEN17=192.222.3.195    # tujuan sebenarnya (diam-diam)

no17() { # alihkan diam-diam setiap koneksi TCP Casper -> Zeruel ke Pen-Pen (DNAT)
  echo "== Soal 17: sihir hitam di Fuyutsuki (TCP $CASPER17 -> $ZERUEL17 dialihkan ke $PENPEN17)"
  { command -v iptables >/dev/null && command -v conntrack >/dev/null; } || paket >/dev/null
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  while iptables -t nat -D PREROUTING -i $IF_TERMINAL -s $CASPER17 -d $ZERUEL17 -p tcp -j DNAT --to-destination $PENPEN17 2>/dev/null; do :; done
  iptables -t nat -A PREROUTING -i $IF_TERMINAL -s $CASPER17 -d $ZERUEL17 -p tcp -j DNAT --to-destination $PENPEN17
  echo; iptables -t nat -S PREROUTING
  echo "   conntrack: $(conntrack --version 2>&1 | head -n 1)"
}

ct17() { # seluruh tabel conntrack (tanpa filter -p: filter di kernel tidak selalu didukung container)
  conntrack -L 2>/dev/null || sed 's/^ipv4 *2 *//' /proc/net/nf_conntrack 2>/dev/null
}

test17() {
  echo "== Uji soal 17 di Fuyutsuki"
  echo "-- counter DNAT (hanya paket PERTAMA tiap koneksi yang lewat tabel nat):"
  iptables -t nat -L PREROUTING -n -v --line-numbers
  echo; echo "-- conntrack TCP Casper -> Zeruel (DIALIHKAN: balasan datang dari Pen-Pen $PENPEN17):"
  ct17 | grep '^tcp' | grep "dst=$ZERUEL17" || echo "   (tidak ada)"
  echo; echo "-- conntrack ICMP Casper -> Zeruel (TIDAK dialihkan: balasan datang dari Zeruel sendiri):"
  ct17 | grep '^icmp' | grep "dst=$ZERUEL17" \
    || echo "   (tidak ada: entri ping hilang ~30 detik; jalankan ini SETELAH test17 Casper selesai, dalam 30 detik)"
}

# ---------- pilih tahap ----------
case "$1" in
  no2) no2 ;;
  no3) no3 ;;
  all) no2; no3 ;;
  test2) test2 ;;
  paket) paket ;;
  no17) no17 ;;
  test17) test17 ;;
  *) echo "Pakai: sh /root/fuyutsuki_backup.sh {no2|no3|all|test2|paket|no17|test17}" ;;
esac
