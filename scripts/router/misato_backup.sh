#!/bin/sh
# =====================================================================
#  K22 - Operation Geofront | Router: Misato
#  File  : /root/misato_backup.sh
#  Pakai : sh /root/misato_backup.sh <tahap>
#  Tahap : no2 no3 all | test2 | paket (persiapan soal berikutnya) | diag10 no10
# =====================================================================

# ---------- PETA INTERFACE (cocokkan dengan label link di GNS3) ----------
IF_UP=eth1        # link ke Gendou             192.222.4.126/30   [label terlihat]
IF_LAN=eth0       # gateway Switch-Cage        192.222.4.65/29    [label terlihat]
PARENT_IP=192.222.4.125   # IP Gendou di link ini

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

pasang() {
  setip $IF_UP 192.222.4.126/30 "link ke Gendou"
  setip $IF_LAN 192.222.4.65/29 "gateway Switch-Cage"
}

no2() {
  echo "== Soal 2: IP interface Misato + IP forwarding"
  forward_on
  pasang
  dns_on
  # Router ujung hanya punya 2 kabel. Kalau ping ke Gendou gagal,
  # kemungkinan uplink dan LAN tertukar: coba tukar sekali.
  if ping -c 2 -W 2 $PARENT_IP >/dev/null 2>&1; then
    echo "   uplink OK: ping ke Gendou ($PARENT_IP) berhasil"
  else
    echo "   ping ke Gendou lewat $IF_UP gagal, mencoba menukar $IF_UP <-> $IF_LAN ..."
    t=$IF_UP; IF_UP=$IF_LAN; IF_LAN=$t
    pasang
    if ping -c 2 -W 2 $PARENT_IP >/dev/null 2>&1; then
      echo "   berhasil setelah ditukar; peta interface di script ini ikut diperbarui"
      sed -i "s/^IF_UP=[a-z0-9]*/IF_UP=$IF_UP/; s/^IF_LAN=[a-z0-9]*/IF_LAN=$IF_LAN/" "$0"
    else
      t=$IF_UP; IF_UP=$IF_LAN; IF_LAN=$t
      pasang
      echo "  !! tetap gagal. Pastikan Gendou sudah no2 dan interface Gendou ke Misato benar."
    fi
  fi
  buang_sisa $IF_UP $IF_LAN
  sisa_iface
  echo; ip -br a
}

no3() {
  echo "== Soal 3: rute statis Misato (router ujung: cukup 1 default route)"
  ip route replace default via $PARENT_IP && echo "   default via $PARENT_IP  (ke Gendou)"
  echo; ip route
}

test2() {
  echo "== Uji soal 2 di Misato"
  ip -br a
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  cek $PARENT_IP "link Gendou-Misato (ujung Gendou)"
}

paket() { dns_on; pkg_install iptables; ipt_fix; iptables --version; }

# =========================== SOAL 10 ===========================
diag10() { # router selain Gendou tidak boleh menerjemahkan alamat
  echo "== Diagnosis soal 10 di Misato"
  if ! command -v iptables >/dev/null 2>&1; then
    echo "  [OK   ] iptables belum terpasang -> Misato tidak mungkin menerjemahkan alamat"; return 0
  fi
  iptables -t nat -L POSTROUTING -n -v --line-numbers
  n=$(iptables -t nat -S POSTROUTING | grep -cE -- '-j (SNAT|MASQUERADE)')
  if [ "$n" -gt 0 ]; then
    echo "  [RUSAK] ada $n rule SNAT/MASQUERADE di Misato (seharusnya hanya Gendou yang menerjemahkan):"
    iptables -t nat -S POSTROUTING | grep -E -- '-j (SNAT|MASQUERADE)' | sed 's/^/            /'
  else
    echo "  [OK   ] tidak ada SNAT/MASQUERADE di Misato"
  fi
}

no10() { # hapus semua penerjemahan alamat di Misato
  echo "== Soal 10: perbaikan NAT di Misato"
  command -v iptables >/dev/null 2>&1 || { echo "   iptables tidak ada, tidak ada yang perlu diperbaiki"; return 0; }
  iptables -t nat -S POSTROUTING | grep -E -- '-j (SNAT|MASQUERADE)' | sed 's/^-A/-D/' | while read -r r; do
    iptables -t nat $r && echo "   hapus: iptables -t nat $r"
  done
  echo; diag10
}

# ---------- pilih tahap ----------
case "$1" in
  no2) no2 ;;
  no3) no3 ;;
  all) no2; no3 ;;
  test2) test2 ;;
  paket) paket ;;
  diag10) diag10 ;;
  no10) no10 ;;
  *) echo "Pakai: sh /root/misato_backup.sh {no2|no3|all|test2|paket|diag10|no10}" ;;
esac
