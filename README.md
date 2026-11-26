# Jarkom-Modul-5-2026-K-22

**Anggota Kelompok**
| Nama                   | NRP        |
| ---------------------- | ---------- |
| Muhamad Sabilil Haq    | 5027251041 |
| M. Faris Roisul Azhar  | 5027251048 |

## Operation Geofront

Praktikum Modul 5 Komunikasi Data dan Jaringan Komputer 2026 membangun jaringan NERV "Geofront": 17 router (Gendou sebagai router pusat dan satu-satunya yang terhubung ke `NAT1`), 17 LAN, dan 16 link antar-router, lalu mengamankannya dengan firewall `iptables`. Prefix IP kelompok kami adalah **192.222.X.X**. Semua node memakai image `ardhptr21/alpinet:latest` atau `ardhptr21/debinet:latest` di GNS3.

### Topologi

Topologi dari soal:

![alt text](assets/topologi/topologi-soal.png)

Topologi K22 di GNS3, lengkap dengan label interface di setiap kabel. Link antar-router memakai kabel langsung (tanpa switch). Nomor interface yang dipakai di seluruh konfigurasi diambil dari label ini.

![alt text](assets/topologi/topologi-k22-label.png)

Tiga kabel yang labelnya tertutup pada gambar di atas (Gendou–Asuka, Hikari–Kaworu, Toji–Switch-Dogma) diperjelas di gambar berikut:

![alt text](assets/topologi/label-gendou-asuka-hikari-kaworu.png)
![alt text](assets/topologi/label-toji-dogma.png)

### Struktur repository

```
Jarkom-Modul-5-2026-K-22/
├── README.md                 <- laporan ini
├── assets/                   <- screenshot bukti tiap soal (assets/<nomor soal>/...)
├── config/
│   ├── router/<Router>.interfaces   <- isi "Edit network configuration" 17 router
│   └── host/<Host>.interfaces       <- isi "Edit network configuration" 25 host
├── scripts/
│   ├── router/<nama>_backup.sh      <- script /root tiap router
│   ├── host/<nama>_backup.sh        <- script /root tiap host
│   └── sabotase/break_*.sh          <- script perusak dari asisten (soal 9, 10, 12), arsip
├── vlsm/Tabel_VLSM_K22.xlsx  <- tabel VLSM (soal 1)
└── gns/                      <- export project GNS3
```

### Cara pengerjaan

- **IP, IP forwarding, rute statis, dan IP host** dipasang lewat menu GNS3 **Configure → Edit network configuration** (isi `/etc/network/interfaces`). Isinya ada di folder [`config/`](config/). GNS3 menerapkan file ini setiap node dinyalakan, jadi konfigurasinya permanen.
- **Instalasi paket, NAT, firewall, listener, dan seluruh pengujian** dikerjakan dengan shell script di `/root` tiap node (sesuai peraturan nomor 5). Setiap node punya **satu** script `/root/<nama>_backup.sh` yang dijalankan per tahap: `sh /root/<nama>_backup.sh <tahap>`. Contohnya `sh /root/gendo_backup.sh no4` untuk mengerjakan soal 4 dan `sh /root/gendo_backup.sh test4` untuk mengujinya.
- Akhiran `_backup` dipakai selama pengerjaan agar tidak menimpa script anggota lain. Soal 5 meminta nama `gendo.sh`; isinya identik dengan [`gendo_backup.sh`](scripts/router/gendo_backup.sh) (tahap `no2` sampai `no5` ada di satu file itu).
- Untuk soal sabotase (9, 10, 12), script juga menyediakan tahap `diag9`, `diag10`, dan `diag12` yang mencari penyebab kerusakan dari kondisi node dan mencetak `[OK]`/`[RUSAK]`, sehingga script perusak tidak perlu dibaca.
- Semua tahap script aman dijalankan berulang (*idempotent*): IP di-*flush* lalu dipasang lagi, rute memakai `ip route replace`, rule `iptables` dicek dengan `-C` sebelum ditambah, dan listener lama dimatikan sebelum yang baru dinyalakan.

## Laporan Praktikum

### 1. Markas tanpa peta — VLSM

Ritsuko harus membuat peta alamat untuk seluruh Geofront. Prefix IP kelompok (`192.222.0.0`) dibagi dengan **VLSM** untuk **17 LAN dan 16 link antar-router**, memakai prefix terkecil yang muat untuk tiap subnet, dan dialokasikan urut dari kebutuhan terbesar.

**Aturan perhitungan:**

- **Kebutuhan IP sebuah LAN** = jumlah host (dari tabel soal) + 1 alamat gateway. Satu container mewakili satu grup host, jadi jumlah host hanya dipakai untuk menghitung ukuran subnet.
- **Kebutuhan IP sebuah link** = 2 (satu alamat untuk tiap ujung router).
- **Prefix** = prefix terbesar (subnet terkecil) yang memenuhi `2^(32 − prefix) − 2 ≥ kebutuhan`. Pengurangan 2 adalah alamat network dan broadcast yang tidak bisa dipakai host.
- **Urutan alokasi**: dari subnet terbesar ke terkecil. Tie-break sesuai soal: kalau ukurannya sama, LAN didahulukan daripada link, lalu mengikuti urutan tabel soal. Soal tidak menetapkan urutan antar-link, jadi 16 link /30 kami urutkan mengikuti cabang topologi (anak Gendou dulu, lalu cabang di bawahnya).
- **Alamat node**: gateway adalah IP usable pertama subnet. Node di switch mendapat IP usable berikutnya sesuai urutan di gambar topologi (kiri ke kanan).

Total alamat yang dibutuhkan 33 subnet adalah **1196 alamat**, sehingga seluruh alokasi muat di blok **192.222.0.0/21** (2048 alamat). Alamat terakhir yang terpakai adalah `192.222.4.171` (broadcast link Shigeru–Makoto).

**Tabel VLSM** (file lengkap: [Tabel_VLSM_K22.xlsx](vlsm/Tabel_VLSM_K22.xlsx)):

| No | Subnet | Tipe | Host | Kebutuhan IP | Network | Prefix | Netmask | Gateway | Broadcast | IP usable | IP terpakai | Sisa | Penghuni |
|---:|---|---|---:|---:|---|---:|---|---|---|---:|---:|---:|---|
| 1 | Quarters (Rei) | LAN | 500 | 501 | 192.222.0.0 | /23 | 255.255.254.0 | 192.222.0.1 | 192.222.1.255 | 510 | 2 | 508 | Rei .1, Quarters .2 |
| 2 | Comm (Hikari) | LAN | 200 | 201 | 192.222.2.0 | /24 | 255.255.255.0 | 192.222.2.1 | 192.222.2.255 | 254 | 2 | 252 | Hikari .1, Comm-Net .2 |
| 3 | Hangar (Yui) | LAN | 100 | 101 | 192.222.3.0 | /25 | 255.255.255.128 | 192.222.3.1 | 192.222.3.127 | 126 | 2 | 124 | Yui .1, Hangar-Crew .2 |
| 4 | Bunker (Kensuke) | LAN | 55 | 56 | 192.222.3.128 | /26 | 255.255.255.192 | 192.222.3.129 | 192.222.3.191 | 62 | 2 | 60 | Kensuke .129, Sachiel .130 |
| 5 | Medic (Maya) | LAN | 26 | 27 | 192.222.3.192 | /27 | 255.255.255.224 | 192.222.3.193 | 192.222.3.223 | 30 | 3 | 27 | Maya .193, Medic-Bay .194, Pen-Pen .195 |
| 6 | Relay (Kaworu) | LAN | 25 | 26 | 192.222.3.224 | /27 | 255.255.255.224 | 192.222.3.225 | 192.222.3.255 | 30 | 2 | 28 | Kaworu .225, Relay-Node .226 |
| 7 | Garden (Shinji) | LAN | 14 | 15 | 192.222.4.0 | /27 | 255.255.255.224 | 192.222.4.1 | 192.222.4.31 | 30 | 2 | 28 | Shinji .1, Garden-Staff .2 |
| 8 | Dock (Mari) | LAN | 12 | 13 | 192.222.4.32 | /28 | 255.255.255.240 | 192.222.4.33 | 192.222.4.47 | 14 | 2 | 12 | Mari .33, Dock-Crew .34 |
| 9 | Lab (Ritsuko) | LAN | 5 | 6 | 192.222.4.48 | /29 | 255.255.255.248 | 192.222.4.49 | 192.222.4.55 | 6 | 3 | 3 | Ritsuko .49, Entry-Plug .50, Dummy-Plug .51 |
| 10 | Terminal (Fuyutsuki) | LAN | 3 | 4 | 192.222.4.56 | /29 | 255.255.255.248 | 192.222.4.57 | 192.222.4.63 | 6 | 4 | 2 | Fuyutsuki .57, Casper .58, Balthasar .59, Melchior .60 |
| 11 | Cage (Misato) | LAN | 3 | 4 | 192.222.4.64 | /29 | 255.255.255.248 | 192.222.4.65 | 192.222.4.71 | 6 | 4 | 2 | Misato .65, Unit-01 .66, Unit-02 .67, Unit-00 .68 |
| 12 | Dogma (Toji) | LAN | 2 | 3 | 192.222.4.72 | /29 | 255.255.255.248 | 192.222.4.73 | 192.222.4.79 | 6 | 3 | 3 | Toji .73, Lilith .74, Adam .75 |
| 13 | Monolith (Shigeru) | LAN | 2 | 3 | 192.222.4.80 | /29 | 255.255.255.248 | 192.222.4.81 | 192.222.4.87 | 6 | 3 | 3 | Shigeru .81, Zeruel .82, Armisael .83 |
| 14 | Radar (Makoto) | LAN | 4 | 5 | 192.222.4.88 | /29 | 255.255.255.248 | 192.222.4.89 | 192.222.4.95 | 6 | 2 | 4 | Makoto .89, Radar-Array .90 |
| 15 | Archive (Asuka) | LAN | 1 | 2 | 192.222.4.96 | /30 | 255.255.255.252 | 192.222.4.97 | 192.222.4.99 | 2 | 2 | 0 | Asuka .97, Archive-Vault .98 |
| 16 | Intel (Kaji) | LAN | 1 | 2 | 192.222.4.100 | /30 | 255.255.255.252 | 192.222.4.101 | 192.222.4.103 | 2 | 2 | 0 | Kaji .101, Spy .102 |
| 17 | Cmd (Gendo) | LAN | 1 | 2 | 192.222.4.104 | /30 | 255.255.255.252 | 192.222.4.105 | 192.222.4.107 | 2 | 2 | 0 | Gendo .105, Tokyo3-Core .106 |
| 18 | Link Gendo-Yui | Link | 2 | 2 | 192.222.4.108 | /30 | 255.255.255.252 | - | 192.222.4.111 | 2 | 2 | 0 | Gendo 192.222.4.109, Yui 192.222.4.110 |
| 19 | Link Gendo-Hikari | Link | 2 | 2 | 192.222.4.112 | /30 | 255.255.255.252 | - | 192.222.4.115 | 2 | 2 | 0 | Gendo 192.222.4.113, Hikari 192.222.4.114 |
| 20 | Link Gendo-Asuka | Link | 2 | 2 | 192.222.4.116 | /30 | 255.255.255.252 | - | 192.222.4.119 | 2 | 2 | 0 | Gendo 192.222.4.117, Asuka 192.222.4.118 |
| 21 | Link Gendo-Kaji | Link | 2 | 2 | 192.222.4.120 | /30 | 255.255.255.252 | - | 192.222.4.123 | 2 | 2 | 0 | Gendo 192.222.4.121, Kaji 192.222.4.122 |
| 22 | Link Gendo-Misato | Link | 2 | 2 | 192.222.4.124 | /30 | 255.255.255.252 | - | 192.222.4.127 | 2 | 2 | 0 | Gendo 192.222.4.125, Misato 192.222.4.126 |
| 23 | Link Gendo-Shigeru | Link | 2 | 2 | 192.222.4.128 | /30 | 255.255.255.252 | - | 192.222.4.131 | 2 | 2 | 0 | Gendo 192.222.4.129, Shigeru 192.222.4.130 |
| 24 | Link Gendo-Fuyutsuki | Link | 2 | 2 | 192.222.4.132 | /30 | 255.255.255.252 | - | 192.222.4.135 | 2 | 2 | 0 | Gendo 192.222.4.133, Fuyutsuki 192.222.4.134 |
| 25 | Link Fuyutsuki-Toji | Link | 2 | 2 | 192.222.4.136 | /30 | 255.255.255.252 | - | 192.222.4.139 | 2 | 2 | 0 | Fuyutsuki 192.222.4.137, Toji 192.222.4.138 |
| 26 | Link Yui-Mari | Link | 2 | 2 | 192.222.4.140 | /30 | 255.255.255.252 | - | 192.222.4.143 | 2 | 2 | 0 | Yui 192.222.4.141, Mari 192.222.4.142 |
| 27 | Link Yui-Rei | Link | 2 | 2 | 192.222.4.144 | /30 | 255.255.255.252 | - | 192.222.4.147 | 2 | 2 | 0 | Yui 192.222.4.145, Rei 192.222.4.146 |
| 28 | Link Yui-Shinji | Link | 2 | 2 | 192.222.4.148 | /30 | 255.255.255.252 | - | 192.222.4.151 | 2 | 2 | 0 | Yui 192.222.4.149, Shinji 192.222.4.150 |
| 29 | Link Hikari-Kaworu | Link | 2 | 2 | 192.222.4.152 | /30 | 255.255.255.252 | - | 192.222.4.155 | 2 | 2 | 0 | Hikari 192.222.4.153, Kaworu 192.222.4.154 |
| 30 | Link Asuka-Kensuke | Link | 2 | 2 | 192.222.4.156 | /30 | 255.255.255.252 | - | 192.222.4.159 | 2 | 2 | 0 | Asuka 192.222.4.157, Kensuke 192.222.4.158 |
| 31 | Link Asuka-Ritsuko | Link | 2 | 2 | 192.222.4.160 | /30 | 255.255.255.252 | - | 192.222.4.163 | 2 | 2 | 0 | Asuka 192.222.4.161, Ritsuko 192.222.4.162 |
| 32 | Link Fuyutsuki-Maya | Link | 2 | 2 | 192.222.4.164 | /30 | 255.255.255.252 | - | 192.222.4.167 | 2 | 2 | 0 | Fuyutsuki 192.222.4.165, Maya 192.222.4.166 |
| 33 | Link Shigeru-Makoto | Link | 2 | 2 | 192.222.4.168 | /30 | 255.255.255.252 | - | 192.222.4.171 | 2 | 2 | 0 | Shigeru 192.222.4.169, Makoto 192.222.4.170 |

**Penjelasan hitungan satu subnet: Switch-Garden (Garden-Staff = 14 host).**

Subnet ini dipilih karena di sinilah jebakan VLSM paling mudah terlewat.

1. Kebutuhan IP = 14 host + 1 gateway (Shinji) = **15 alamat usable**.
2. Coba /28: `2^(32−28) − 2 = 16 − 2 = 14` alamat usable. Ternyata **tidak cukup**, karena 14 < 15. Kalau hanya melihat "14 host", /28 terlihat pas, padahal gateway juga memakan satu alamat.
3. Naik ke /27: `2^(32−27) − 2 = 32 − 2 = 30` alamat usable. Cukup, jadi prefix-nya **/27** (netmask `255.255.255.224`).
4. Posisi alokasi: subnet /27 dialokasikan setelah semua subnet yang lebih besar (/23, /24, /25, /26) dan setelah Medic serta Relay (sama-sama /27, tapi urutan tabelnya lebih awal). Alamat berikutnya yang tersedia adalah `192.222.4.0`. Alamat ini sudah berada di kelipatan 32, jadi bisa langsung dipakai sebagai awal blok /27.
5. Hasil:
   - Network `192.222.4.0/27`
   - Gateway Shinji `192.222.4.1` (usable pertama)
   - Garden-Staff `192.222.4.2`
   - Usable sampai `192.222.4.30`
   - Broadcast `192.222.4.31`
   - IP terpakai 2 dari 30 usable, sisa 28

Pola yang sama berlaku untuk subnet terbesar. Switch-Quarters (500 host) butuh 501 alamat, sedangkan /24 hanya punya 254 usable. Prefix /23 punya `512 − 2 = 510` usable, jadi Quarters mendapat `192.222.0.0/23` (`192.222.0.0` sampai `192.222.1.255`).

**Gambar pohon IP.** Subnet yang dilewati jalur **Dummy-Plug → Armisael** dilingkari merah (file vektor: [pohon-ip.svg](assets/1/pohon-ip.svg)).

![alt text](assets/1/pohon-ip.png)

Paket dari Dummy-Plug (`192.222.4.51`) menuju Armisael (`192.222.4.83`) melewati 5 subnet:

| Urutan | Subnet | Network | Dilewati oleh |
|---:|---|---|---|
| 1 | Switch-Lab | `192.222.4.48/29` | Dummy-Plug → gateway Ritsuko (`.49`) |
| 2 | Link Asuka–Ritsuko | `192.222.4.160/30` | Ritsuko (`.162`) → Asuka (`.161`) |
| 3 | Link Gendou–Asuka | `192.222.4.116/30` | Asuka (`.118`) → Gendou (`.117`) |
| 4 | Link Gendou–Shigeru | `192.222.4.128/30` | Gendou (`.129`) → Shigeru (`.130`) |
| 5 | Switch-Monolith | `192.222.4.80/29` | Shigeru (`.81`) → Armisael (`.83`) |

---

### 2. Geofront gelap gulita — IP interface router dan IP forwarding

Semua node dipasang di GNS3 sesuai topologi. Setiap interface router diberi IP sesuai tabel VLSM soal 1, lalu IP forwarding diaktifkan di semua router. Hanya **Gendou** yang terhubung ke `NAT1`, dan interface itu (`eth10`) mendapat alamat lewat **DHCP**.

**Peta interface setiap router** (dari label kabel di topologi):

| Router | Interface → tujuan (IP) |
|---|---|
| **Gendou** | `eth1` Yui (192.222.4.109/30)<br>`eth2` Hikari (192.222.4.113/30)<br>`eth3` Asuka (192.222.4.117/30)<br>`eth4` Kaji (192.222.4.121/30)<br>`eth5` Misato (192.222.4.125/30)<br>`eth6` Shigeru (192.222.4.129/30)<br>`eth8` Fuyutsuki (192.222.4.133/30)<br>`eth9` Switch-Cmd (192.222.4.105/30)<br>`eth10` NAT1 (DHCP) |
| **Yui** | `eth0` Mari (192.222.4.141/30)<br>`eth1` Gendou (192.222.4.110/30)<br>`eth2` Rei (192.222.4.145/30)<br>`eth3` Shinji (192.222.4.149/30)<br>`eth4` Switch-Hangar (192.222.3.1/25) |
| **Hikari** | `eth0` Gendou (192.222.4.114/30)<br>`eth1` Switch-Comm (192.222.2.1/24)<br>`eth2` Kaworu (192.222.4.153/30) |
| **Asuka** | `eth0` Kensuke (192.222.4.157/30)<br>`eth1` Gendou (192.222.4.118/30)<br>`eth2` Ritsuko (192.222.4.161/30)<br>`eth3` Switch-Archive (192.222.4.97/30) |
| **Kaji** | `eth0` Switch-Intel (192.222.4.101/30)<br>`eth1` Gendou (192.222.4.122/30) |
| **Misato** | `eth0` Switch-Cage (192.222.4.65/29)<br>`eth1` Gendou (192.222.4.126/30) |
| **Shigeru** | `eth0` Makoto (192.222.4.169/30)<br>`eth1` Gendou (192.222.4.130/30)<br>`eth2` Switch-Monolith (192.222.4.81/29) |
| **Fuyutsuki** | `eth0` Switch-Terminal (192.222.4.57/29)<br>`eth1` Gendou (192.222.4.134/30)<br>`eth2` Maya (192.222.4.165/30)<br>`eth3` Toji (192.222.4.137/30) |
| **Mari** | `eth0` Switch-Dock (192.222.4.33/28)<br>`eth1` Yui (192.222.4.142/30) |
| **Rei** | `eth0` Switch-Quarters (192.222.0.1/23)<br>`eth1` Yui (192.222.4.146/30) |
| **Shinji** | `eth0` Switch-Garden (192.222.4.1/27)<br>`eth1` Yui (192.222.4.150/30) |
| **Kaworu** | `eth0` Hikari (192.222.4.154/30)<br>`eth1` Switch-Relay (192.222.3.225/27) |
| **Kensuke** | `eth0` Asuka (192.222.4.158/30)<br>`eth1` Switch-Bunker (192.222.3.129/26) |
| **Ritsuko** | `eth0` Asuka (192.222.4.162/30)<br>`eth1` Switch-Lab (192.222.4.49/29) |
| **Makoto** | `eth0` Shigeru (192.222.4.170/30)<br>`eth1` Switch-Radar (192.222.4.89/29) |
| **Maya** | `eth0` Fuyutsuki (192.222.4.166/30)<br>`eth1` Switch-Medic (192.222.3.193/27) |
| **Toji** | `eth0` Switch-Dogma (192.222.4.73/29)<br>`eth1` Fuyutsuki (192.222.4.138/30) |

**Konfigurasi.** Contoh router ujung, **Misato**:

```
# Misato - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Cage
auto eth0
iface eth0 inet static
    address 192.222.4.65
    netmask 255.255.255.248
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.126
    netmask 255.255.255.252
    gateway 192.222.4.125
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

Penjelasan baris-barisnya:

- `iface ethX inet static` + `address` + `netmask`: memberi IP statis ke interface sesuai tabel VLSM.
- `up echo 1 > /proc/sys/net/ipv4/ip_forward`: mengaktifkan **IP forwarding** setiap interface pertama dinyalakan. Tanpa ini, Linux membuang paket yang bukan untuk dirinya sendiri dan tidak bertindak sebagai router.
- `gateway 192.222.4.125`: default route ke router induk. Ini bagian dari soal 3.
- `up echo nameserver 8.8.8.8 > /etc/resolv.conf`: resolver DNS, persiapan untuk soal 4.

Pada Gendou, interface ke NAT1 memakai DHCP:

```
auto eth10
iface eth10 inet dhcp
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

<details>
<summary><b>Konfigurasi lengkap ke-17 router (klik untuk membuka)</b></summary>

Baris `up ip route replace ...` adalah rute statis soal 3. File per router ada di [`config/router/`](config/router/).

**Gendou** — [`config/router/Gendou.interfaces`](config/router/Gendou.interfaces)

```
# Gendou - K22 (router)
auto lo
iface lo inet loopback

# link ke Yui
auto eth1
iface eth1 inet static
    address 192.222.4.109
    netmask 255.255.255.252
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up ip route replace 192.222.0.0/23 via 192.222.4.110
    up ip route replace 192.222.3.0/25 via 192.222.4.110
    up ip route replace 192.222.4.0/27 via 192.222.4.110
    up ip route replace 192.222.4.32/28 via 192.222.4.110
    up ip route replace 192.222.4.140/30 via 192.222.4.110
    up ip route replace 192.222.4.144/29 via 192.222.4.110

# link ke Hikari
auto eth2
iface eth2 inet static
    address 192.222.4.113
    netmask 255.255.255.252
    up ip route replace 192.222.2.0/24 via 192.222.4.114
    up ip route replace 192.222.3.224/27 via 192.222.4.114
    up ip route replace 192.222.4.152/30 via 192.222.4.114

# link ke Asuka
auto eth3
iface eth3 inet static
    address 192.222.4.117
    netmask 255.255.255.252
    up ip route replace 192.222.3.128/26 via 192.222.4.118
    up ip route replace 192.222.4.48/29 via 192.222.4.118
    up ip route replace 192.222.4.96/30 via 192.222.4.118
    up ip route replace 192.222.4.156/30 via 192.222.4.118
    up ip route replace 192.222.4.160/30 via 192.222.4.118

# link ke Kaji
auto eth4
iface eth4 inet static
    address 192.222.4.121
    netmask 255.255.255.252
    up ip route replace 192.222.4.100/30 via 192.222.4.122

# link ke Misato
auto eth5
iface eth5 inet static
    address 192.222.4.125
    netmask 255.255.255.252
    up ip route replace 192.222.4.64/29 via 192.222.4.126

# link ke Shigeru
auto eth6
iface eth6 inet static
    address 192.222.4.129
    netmask 255.255.255.252
    up ip route replace 192.222.4.80/28 via 192.222.4.130
    up ip route replace 192.222.4.168/30 via 192.222.4.130

# link ke Fuyutsuki
auto eth8
iface eth8 inet static
    address 192.222.4.133
    netmask 255.255.255.252
    up ip route replace 192.222.4.56/29 via 192.222.4.134
    up ip route replace 192.222.3.192/27 via 192.222.4.134
    up ip route replace 192.222.4.72/29 via 192.222.4.134
    up ip route replace 192.222.4.136/30 via 192.222.4.134
    up ip route replace 192.222.4.164/30 via 192.222.4.134

# gateway Switch-Cmd
auto eth9
iface eth9 inet static
    address 192.222.4.105
    netmask 255.255.255.252

# ke NAT1 (DHCP)
auto eth10
iface eth10 inet dhcp
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Yui** — [`config/router/Yui.interfaces`](config/router/Yui.interfaces)

```
# Yui - K22 (router)
auto lo
iface lo inet loopback

# link ke Mari
auto eth0
iface eth0 inet static
    address 192.222.4.141
    netmask 255.255.255.252
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up ip route replace 192.222.4.32/28 via 192.222.4.142

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.110
    netmask 255.255.255.252
    gateway 192.222.4.109
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# link ke Rei
auto eth2
iface eth2 inet static
    address 192.222.4.145
    netmask 255.255.255.252
    up ip route replace 192.222.0.0/23 via 192.222.4.146

# link ke Shinji
auto eth3
iface eth3 inet static
    address 192.222.4.149
    netmask 255.255.255.252
    up ip route replace 192.222.4.0/27 via 192.222.4.150

# gateway Switch-Hangar
auto eth4
iface eth4 inet static
    address 192.222.3.1
    netmask 255.255.255.128
```

**Hikari** — [`config/router/Hikari.interfaces`](config/router/Hikari.interfaces)

```
# Hikari - K22 (router)
auto lo
iface lo inet loopback

# link ke Gendou
auto eth0
iface eth0 inet static
    address 192.222.4.114
    netmask 255.255.255.252
    gateway 192.222.4.113
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Comm
auto eth1
iface eth1 inet static
    address 192.222.2.1
    netmask 255.255.255.0

# link ke Kaworu
auto eth2
iface eth2 inet static
    address 192.222.4.153
    netmask 255.255.255.252
    up ip route replace 192.222.3.224/27 via 192.222.4.154
```

**Asuka** — [`config/router/Asuka.interfaces`](config/router/Asuka.interfaces)

```
# Asuka - K22 (router)
auto lo
iface lo inet loopback

# link ke Kensuke
auto eth0
iface eth0 inet static
    address 192.222.4.157
    netmask 255.255.255.252
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up ip route replace 192.222.3.128/26 via 192.222.4.158

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.118
    netmask 255.255.255.252
    gateway 192.222.4.117
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# link ke Ritsuko
auto eth2
iface eth2 inet static
    address 192.222.4.161
    netmask 255.255.255.252
    up ip route replace 192.222.4.48/29 via 192.222.4.162

# gateway Switch-Archive
auto eth3
iface eth3 inet static
    address 192.222.4.97
    netmask 255.255.255.252
```

**Kaji** — [`config/router/Kaji.interfaces`](config/router/Kaji.interfaces)

```
# Kaji - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Intel
auto eth0
iface eth0 inet static
    address 192.222.4.101
    netmask 255.255.255.252
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.122
    netmask 255.255.255.252
    gateway 192.222.4.121
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Misato** — [`config/router/Misato.interfaces`](config/router/Misato.interfaces)

```
# Misato - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Cage
auto eth0
iface eth0 inet static
    address 192.222.4.65
    netmask 255.255.255.248
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.126
    netmask 255.255.255.252
    gateway 192.222.4.125
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Shigeru** — [`config/router/Shigeru.interfaces`](config/router/Shigeru.interfaces)

```
# Shigeru - K22 (router)
auto lo
iface lo inet loopback

# link ke Makoto
auto eth0
iface eth0 inet static
    address 192.222.4.169
    netmask 255.255.255.252
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up ip route replace 192.222.4.88/29 via 192.222.4.170

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.130
    netmask 255.255.255.252
    gateway 192.222.4.129
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Monolith
auto eth2
iface eth2 inet static
    address 192.222.4.81
    netmask 255.255.255.248
```

**Fuyutsuki** — [`config/router/Fuyutsuki.interfaces`](config/router/Fuyutsuki.interfaces)

```
# Fuyutsuki - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Terminal
auto eth0
iface eth0 inet static
    address 192.222.4.57
    netmask 255.255.255.248
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.134
    netmask 255.255.255.252
    gateway 192.222.4.133
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# link ke Maya
auto eth2
iface eth2 inet static
    address 192.222.4.165
    netmask 255.255.255.252
    up ip route replace 192.222.3.192/27 via 192.222.4.166

# link ke Toji
auto eth3
iface eth3 inet static
    address 192.222.4.137
    netmask 255.255.255.252
    up ip route replace 192.222.4.72/29 via 192.222.4.138
```

**Mari** — [`config/router/Mari.interfaces`](config/router/Mari.interfaces)

```
# Mari - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Dock
auto eth0
iface eth0 inet static
    address 192.222.4.33
    netmask 255.255.255.240
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Yui
auto eth1
iface eth1 inet static
    address 192.222.4.142
    netmask 255.255.255.252
    gateway 192.222.4.141
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Rei** — [`config/router/Rei.interfaces`](config/router/Rei.interfaces)

```
# Rei - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Quarters
auto eth0
iface eth0 inet static
    address 192.222.0.1
    netmask 255.255.254.0
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Yui
auto eth1
iface eth1 inet static
    address 192.222.4.146
    netmask 255.255.255.252
    gateway 192.222.4.145
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Shinji** — [`config/router/Shinji.interfaces`](config/router/Shinji.interfaces)

```
# Shinji - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Garden
auto eth0
iface eth0 inet static
    address 192.222.4.1
    netmask 255.255.255.224
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Yui
auto eth1
iface eth1 inet static
    address 192.222.4.150
    netmask 255.255.255.252
    gateway 192.222.4.149
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Kaworu** — [`config/router/Kaworu.interfaces`](config/router/Kaworu.interfaces)

```
# Kaworu - K22 (router)
auto lo
iface lo inet loopback

# link ke Hikari
auto eth0
iface eth0 inet static
    address 192.222.4.154
    netmask 255.255.255.252
    gateway 192.222.4.153
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Relay
auto eth1
iface eth1 inet static
    address 192.222.3.225
    netmask 255.255.255.224
```

**Kensuke** — [`config/router/Kensuke.interfaces`](config/router/Kensuke.interfaces)

```
# Kensuke - K22 (router)
auto lo
iface lo inet loopback

# link ke Asuka
auto eth0
iface eth0 inet static
    address 192.222.4.158
    netmask 255.255.255.252
    gateway 192.222.4.157
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Bunker
auto eth1
iface eth1 inet static
    address 192.222.3.129
    netmask 255.255.255.192
```

**Ritsuko** — [`config/router/Ritsuko.interfaces`](config/router/Ritsuko.interfaces)

```
# Ritsuko - K22 (router)
auto lo
iface lo inet loopback

# link ke Asuka
auto eth0
iface eth0 inet static
    address 192.222.4.162
    netmask 255.255.255.252
    gateway 192.222.4.161
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Lab
auto eth1
iface eth1 inet static
    address 192.222.4.49
    netmask 255.255.255.248
```

**Makoto** — [`config/router/Makoto.interfaces`](config/router/Makoto.interfaces)

```
# Makoto - K22 (router)
auto lo
iface lo inet loopback

# link ke Shigeru
auto eth0
iface eth0 inet static
    address 192.222.4.170
    netmask 255.255.255.252
    gateway 192.222.4.169
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Radar
auto eth1
iface eth1 inet static
    address 192.222.4.89
    netmask 255.255.255.248
```

**Maya** — [`config/router/Maya.interfaces`](config/router/Maya.interfaces)

```
# Maya - K22 (router)
auto lo
iface lo inet loopback

# link ke Fuyutsuki
auto eth0
iface eth0 inet static
    address 192.222.4.166
    netmask 255.255.255.252
    gateway 192.222.4.165
    up echo 1 > /proc/sys/net/ipv4/ip_forward
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# gateway Switch-Medic
auto eth1
iface eth1 inet static
    address 192.222.3.193
    netmask 255.255.255.224
```

**Toji** — [`config/router/Toji.interfaces`](config/router/Toji.interfaces)

```
# Toji - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Dogma
auto eth0
iface eth0 inet static
    address 192.222.4.73
    netmask 255.255.255.248
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Fuyutsuki
auto eth1
iface eth1 inet static
    address 192.222.4.138
    netmask 255.255.255.252
    gateway 192.222.4.137
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

</details>

**Pengujian.** Di setiap router dijalankan:

```bash
sh /root/<router>_backup.sh test2
```

Tahap `test2` menampilkan `ip -br a`, nilai `ip_forward`, lalu ping ke IP router tetangga di ujung setiap link. Potongan fungsinya ([`yui_backup.sh`](scripts/router/yui_backup.sh)):

```bash
test2() {
  echo "== Uji soal 2 di Yui"
  ip -br a
  echo "   ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  cek $PARENT_IP "link Gendou-Yui (ujung Gendou)"
  cek 192.222.4.142 "link Yui-Mari"
  cek 192.222.4.146 "link Yui-Rei"
  cek 192.222.4.150 "link Yui-Shinji"
}
```

Fungsi `cek` melakukan `ping -c 2 -W 2` ke IP tujuan, lalu mencetak `[OK]` beserta ringkasan `packets transmitted/received`. Kalau tidak ada balasan, yang tercetak `[GAGAL]`.

- `ip -br a` dan `ip route` di **Gendou**: semua interface terisi sesuai tabel, dan `eth10` mendapat `192.168.122.177/24` dari DHCP NAT1.

![alt text](assets/2/ip-br-ip-route-gendou.png)

- `test2` di **Gendou**: `ip_forward = 1`, dan ke-7 link ke anak Gendou (Yui, Hikari, Asuka, Kaji, Misato, Shigeru, Fuyutsuki) `[OK]` dengan 0% packet loss.

![alt text](assets/2/test2-gendou.png)

- `test2` di **Yui**: link ke Gendou, Mari, Rei, dan Shinji `[OK]`.

![alt text](assets/2/test2-yui.png)

- `ip -br a` di router lainnya, menunjukkan IP setiap interface sesuai tabel VLSM:

  - Hikari

    ![alt text](assets/2/test2-hikari.png)

  - Asuka

    ![alt text](assets/2/test2-asuka.png)

  - Kaji

    ![alt text](assets/2/test2-kaji.png)

  - Misato

    ![alt text](assets/2/test2-misato.png)

  - Shigeru

    ![alt text](assets/2/test2-shigeru.png)

  - Fuyutsuki

    ![alt text](assets/2/test2-fuyutsuki.png)

  - Mari

    ![alt text](assets/2/test2-mari.png)

  - Rei

    ![alt text](assets/2/test2-rei.png)

  - Shinji

    ![alt text](assets/2/test2-shinji.png)

  - Kaworu

    ![alt text](assets/2/test2-kaworu.png)

  - Kensuke

    ![alt text](assets/2/test2-kensuke.png)

  - Ritsuko

    ![alt text](assets/2/test2-ritsuko.png)

  - Makoto

    ![alt text](assets/2/test2-makoto.png)

  - Maya

    ![alt text](assets/2/test2-maya.png)

  - Toji

    ![alt text](assets/2/test2-toji.png)

Sisa link di bawah router tingkat kedua (Hikari–Kaworu, Asuka–Kensuke, Asuka–Ritsuko, Shigeru–Makoto, Fuyutsuki–Maya, Fuyutsuki–Toji) juga terbukti hidup lewat `test3` di Gendou (soal 3). Di sana ujung terjauh setiap link di-ping, dan hasilnya semua `[OK]`.

**Ringkasan ke-16 link:**

| Link | Network | Ujung induk | Ujung anak | Hasil ping |
|---|---|---|---|---|
| Gendou–Yui | `192.222.4.108/30` | Gendou 192.222.4.109 | Yui 192.222.4.110 | OK |
| Gendou–Hikari | `192.222.4.112/30` | Gendou 192.222.4.113 | Hikari 192.222.4.114 | OK |
| Gendou–Asuka | `192.222.4.116/30` | Gendou 192.222.4.117 | Asuka 192.222.4.118 | OK |
| Gendou–Kaji | `192.222.4.120/30` | Gendou 192.222.4.121 | Kaji 192.222.4.122 | OK |
| Gendou–Misato | `192.222.4.124/30` | Gendou 192.222.4.125 | Misato 192.222.4.126 | OK |
| Gendou–Shigeru | `192.222.4.128/30` | Gendou 192.222.4.129 | Shigeru 192.222.4.130 | OK |
| Gendou–Fuyutsuki | `192.222.4.132/30` | Gendou 192.222.4.133 | Fuyutsuki 192.222.4.134 | OK |
| Fuyutsuki–Toji | `192.222.4.136/30` | Fuyutsuki 192.222.4.137 | Toji 192.222.4.138 | OK |
| Yui–Mari | `192.222.4.140/30` | Yui 192.222.4.141 | Mari 192.222.4.142 | OK |
| Yui–Rei | `192.222.4.144/30` | Yui 192.222.4.145 | Rei 192.222.4.146 | OK |
| Yui–Shinji | `192.222.4.148/30` | Yui 192.222.4.149 | Shinji 192.222.4.150 | OK |
| Hikari–Kaworu | `192.222.4.152/30` | Hikari 192.222.4.153 | Kaworu 192.222.4.154 | OK |
| Asuka–Kensuke | `192.222.4.156/30` | Asuka 192.222.4.157 | Kensuke 192.222.4.158 | OK |
| Asuka–Ritsuko | `192.222.4.160/30` | Asuka 192.222.4.161 | Ritsuko 192.222.4.162 | OK |
| Fuyutsuki–Maya | `192.222.4.164/30` | Fuyutsuki 192.222.4.165 | Maya 192.222.4.166 | OK |
| Shigeru–Makoto | `192.222.4.168/30` | Shigeru 192.222.4.169 | Makoto 192.222.4.170 | OK |

---

### 3. Pulau-pulau yang terpisah — routing statis

Semua subnet dihubungkan dengan **routing statis** memakai jumlah rute sesedikit mungkin. Jalur dibangun dari Gendou ke bawah, cabang demi cabang:

- **Router ujung** (Mari, Rei, Shinji, Kaworu, Kensuke, Ritsuko, Kaji, Misato, Makoto, Maya, Toji) cukup punya **1 rute**: default route ke router induknya. Semua subnet lain berada "di atas".
- **Router tengah** (Yui, Hikari, Asuka, Shigeru, Fuyutsuki) punya default route ke Gendou, ditambah rute ke LAN di belakang anak-anaknya. Subnet yang terhubung langsung tidak perlu rute karena sudah dikenal kernel.
- **Gendou** memakai default route ke NAT1 (didapat otomatis dari DHCP), ditambah rute ke setiap subnet yang tidak terhubung langsung dengannya.

**Tabel rute:**

| Router | Default route | Rute statis lain |
|---|---|---|
| **Gendou** | dari DHCP NAT1 (`192.168.122.1`) | 23 rute (lihat tabel di bawah) |
| **Yui** | `192.222.4.109` | `192.222.4.32/28` via `192.222.4.142`<br>`192.222.0.0/23` via `192.222.4.146`<br>`192.222.4.0/27` via `192.222.4.150` |
| **Hikari** | `192.222.4.113` | `192.222.3.224/27` via `192.222.4.154` |
| **Asuka** | `192.222.4.117` | `192.222.3.128/26` via `192.222.4.158`<br>`192.222.4.48/29` via `192.222.4.162` |
| **Kaji** | `192.222.4.121` | – |
| **Misato** | `192.222.4.125` | – |
| **Shigeru** | `192.222.4.129` | `192.222.4.88/29` via `192.222.4.170` |
| **Fuyutsuki** | `192.222.4.133` | `192.222.3.192/27` via `192.222.4.166`<br>`192.222.4.72/29` via `192.222.4.138` |
| **Mari** | `192.222.4.141` | – |
| **Rei** | `192.222.4.145` | – |
| **Shinji** | `192.222.4.149` | – |
| **Kaworu** | `192.222.4.153` | – |
| **Kensuke** | `192.222.4.157` | – |
| **Ritsuko** | `192.222.4.161` | – |
| **Makoto** | `192.222.4.169` | – |
| **Maya** | `192.222.4.165` | – |
| **Toji** | `192.222.4.137` | – |

**Rute statis di Gendou (23 rute):**

| Cabang (next-hop) | Network | Keterangan |
|---|---|---|
| Yui (`192.222.4.110`) | `192.222.0.0/23` | Switch-Quarters |
| Yui (`192.222.4.110`) | `192.222.3.0/25` | Switch-Hangar |
| Yui (`192.222.4.110`) | `192.222.4.0/27` | Switch-Garden |
| Yui (`192.222.4.110`) | `192.222.4.32/28` | Switch-Dock |
| Yui (`192.222.4.110`) | `192.222.4.140/30` | link Yui-Mari |
| Yui (`192.222.4.110`) | `192.222.4.144/29` | RINGKASAN link Yui-Rei + Yui-Shinji |
| Hikari (`192.222.4.114`) | `192.222.2.0/24` | Switch-Comm |
| Hikari (`192.222.4.114`) | `192.222.3.224/27` | Switch-Relay |
| Hikari (`192.222.4.114`) | `192.222.4.152/30` | link Hikari-Kaworu |
| Asuka (`192.222.4.118`) | `192.222.3.128/26` | Switch-Bunker |
| Asuka (`192.222.4.118`) | `192.222.4.48/29` | Switch-Lab |
| Asuka (`192.222.4.118`) | `192.222.4.96/30` | Switch-Archive |
| Asuka (`192.222.4.118`) | `192.222.4.156/30` | link Asuka-Kensuke |
| Asuka (`192.222.4.118`) | `192.222.4.160/30` | link Asuka-Ritsuko |
| Kaji (`192.222.4.122`) | `192.222.4.100/30` | Switch-Intel |
| Misato (`192.222.4.126`) | `192.222.4.64/29` | Switch-Cage |
| Shigeru (`192.222.4.130`) | `192.222.4.80/28` | RINGKASAN Switch-Monolith + Switch-Radar |
| Shigeru (`192.222.4.130`) | `192.222.4.168/30` | link Shigeru-Makoto |
| Fuyutsuki (`192.222.4.134`) | `192.222.4.56/29` | Switch-Terminal |
| Fuyutsuki (`192.222.4.134`) | `192.222.3.192/27` | Switch-Medic |
| Fuyutsuki (`192.222.4.134`) | `192.222.4.72/29` | Switch-Dogma |
| Fuyutsuki (`192.222.4.134`) | `192.222.4.136/30` | link Fuyutsuki-Toji |
| Fuyutsuki (`192.222.4.134`) | `192.222.4.164/30` | link Fuyutsuki-Maya |

Total rute statis di seluruh jaringan adalah **48**:

- Gendou: 23
- Yui: 3 + default
- Hikari: 1 + default
- Asuka: 2 + default
- Shigeru: 1 + default
- Fuyutsuki: 2 + default
- 11 router ujung: masing-masing 1 default

**Peringkasan rute (route summarization).** Soal mewajibkan subnet satu cabang yang bisa digabung *tepat* menjadi satu CIDR untuk diringkas. Syaratnya ada dua: semua subnet yang digabung berada di cabang yang sama, dan blok CIDR hasil gabungan tidak berisi alamat milik cabang lain. Ada dua pasangan yang memenuhi syarat:

1. **`192.222.4.80/28` via Shigeru** = Switch-Monolith `192.222.4.80/29` + Switch-Radar `192.222.4.88/29`.

```
4.80  = 0101 0000   (Monolith, 4.80 - 4.87)
4.88  = 0101 1000   (Radar,    4.88 - 4.95)
        ^^^^ ----   4 bit pertama oktet terakhir sama -> 24 + 4 = /28
4.80/28 mencakup 4.80 - 4.95 = tepat Monolith + Radar, keduanya di cabang Shigeru
```

2. **`192.222.4.144/29` via Yui** = link Yui–Rei `192.222.4.144/30` + link Yui–Shinji `192.222.4.148/30`. Blok `4.144`–`4.151` tepat berisi kedua link itu, dan keduanya di cabang Yui.

Pasangan lain tidak bisa diringkas. Contohnya:

- Switch-Garden `4.0/27` + Switch-Dock `4.32/28` (keduanya cabang Yui) bukan satu blok CIDR utuh. Ringkasan terkecil yang mencakup keduanya adalah `4.0/26` (`4.0`–`4.63`), padahal blok itu ikut mencakup Switch-Lab (cabang Asuka) dan Switch-Terminal (cabang Fuyutsuki).
- Link Yui–Mari `4.140/30` hanya bisa digabung dengan `4.136/30` menjadi `4.136/29`, padahal `4.136/30` adalah link Fuyutsuki–Toji (cabang lain).
- Link Asuka–Kensuke `4.156/30` dan Asuka–Ritsuko `4.160/30` berdampingan, tapi tidak berada dalam satu blok /29 yang sejajar (`4.152/29` dan `4.160/29` masing-masing ikut berisi link cabang lain).

**Implementasi.** Default route router non-Gendou ditulis dengan kata kunci `gateway`. Rute statis lain ditulis sebagai baris `up ip route replace <network> via <next-hop>` di dalam blok interface yang menuju next-hop tersebut, supaya interface itu sudah aktif saat rutenya dipasang. Contoh router tengah, **Fuyutsuki**:

```
# Fuyutsuki - K22 (router)
auto lo
iface lo inet loopback

# gateway Switch-Terminal
auto eth0
iface eth0 inet static
    address 192.222.4.57
    netmask 255.255.255.248
    up echo 1 > /proc/sys/net/ipv4/ip_forward

# link ke Gendou
auto eth1
iface eth1 inet static
    address 192.222.4.134
    netmask 255.255.255.252
    gateway 192.222.4.133
    up echo nameserver 8.8.8.8 > /etc/resolv.conf

# link ke Maya
auto eth2
iface eth2 inet static
    address 192.222.4.165
    netmask 255.255.255.252
    up ip route replace 192.222.3.192/27 via 192.222.4.166

# link ke Toji
auto eth3
iface eth3 inet static
    address 192.222.4.137
    netmask 255.255.255.252
    up ip route replace 192.222.4.72/29 via 192.222.4.138
```

Rute yang sama juga tersedia sebagai script (tahap `no3`, memakai `ip route replace` sehingga aman dijalankan berulang). Tahap ini juga dipakai untuk memulihkan rute di soal 20:

```bash
no3() {
  echo "== Soal 3: rute statis Fuyutsuki (1 default ke atas + subnet di bawahnya)"
  ip route replace default via $PARENT_IP && echo "   default via $PARENT_IP  (ke Gendou)"
  rt 192.222.3.192/27 192.222.4.166 "Switch-Medic lewat Maya"
  rt 192.222.4.72/29 192.222.4.138 "Switch-Dogma lewat Toji"
  echo; ip route
}
```

**Node uji.** Soal meminta node uji (Armisael, Lilith, Sachiel, Comm-Net) diberi IP dan gateway sementara untuk soal 3–5. Script host menyediakan tahap `tmp` untuk itu, yaitu `ip addr add` dan `ip route replace default` tanpa menyimpan ke file:

```bash
tmp() { # soal 3-5: IP dan gateway SEMENTARA untuk node uji
  echo "== IP sementara (soal 3-5) di $(hostname)"
  pasang_ip
  ip -br a show $IFC; ip route
  cek $GW "gateway"
}

pasang_ip() { # IP + gateway + DNS, langsung aktif (belum permanen)
  ip addr flush dev $IFC
  ip addr add $IP/$PREFIX dev $IFC
  ip link set dev $IFC up
  ip route replace default via $GW
  dns_on
}
```

**Pengujian:**

- `sh /root/gendo_backup.sh test3` di Gendou: menampilkan tabel routing, lalu ping ke 16 gateway LAN dan 9 ujung link terjauh. Semuanya `[OK]`, jadi setiap subnet bisa dijangkau dan setiap router punya rute balik.

![alt text](assets/3/test3-gendou-1.png)
![alt text](assets/3/test3-gendou-2.png)

- `sh /root/armisael_backup.sh test3` di Armisael: ping ke **Lilith** (`192.222.4.74`), **Sachiel** (`192.222.3.130`), dan **Comm-Net** (`192.222.2.2`). Ketiganya berhasil dengan 0% packet loss.

![alt text](assets/3/test3-armisael.png)

| Dari | Ke | Jalur | Hasil |
|---|---|---|---|
| Armisael `192.222.4.83` | Lilith `192.222.4.74` | Shigeru → Gendou → Fuyutsuki → Toji | 2/2 diterima |
| Armisael `192.222.4.83` | Sachiel `192.222.3.130` | Shigeru → Gendou → Asuka → Kensuke | 2/2 diterima |
| Armisael `192.222.4.83` | Comm-Net `192.222.2.2` | Shigeru → Gendou → Hikari | 2/2 diterima |

---

### 4. Haus kabar dari dunia luar — NAT lewat Gendou

Seluruh jaringan diberi akses internet lewat Gendou dengan ketentuan berikut:

- Konfigurasi tidak boleh perlu diubah saat IP dari NAT1 berganti.
- Hanya traffic dari prefix internal yang keluar lewat NAT1 yang diterjemahkan alamatnya.
- Traffic antar-LAN tetap membawa alamat asli pengirim.
- Node yang nanti memasang paket harus bisa me-resolve nama domain.

Dijalankan di Gendou: `sh /root/gendo_backup.sh no4` ([`gendo_backup.sh`](scripts/router/gendo_backup.sh)).

```bash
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
```

Rule intinya:

```bash
iptables -t nat -A POSTROUTING -s 192.222.0.0/16 -o eth10 -j MASQUERADE
```

- **`-t nat -A POSTROUTING`**: penerjemahan alamat **sumber** dilakukan di POSTROUTING, yaitu setelah keputusan routing dan tepat sebelum paket keluar dari interface.
- **`-j MASQUERADE`** (bukan `SNAT --to-source`): alamat sumber diganti dengan IP yang **sedang** dimiliki `eth10`, dibaca otomatis setiap ada koneksi baru. Kalau NAT1 memberi IP DHCP yang berbeda, rule tidak perlu diubah. Rule SNAT harus menulis IP-nya secara tetap, jadi akan rusak saat IP berganti.
- **`-s 192.222.0.0/16`**: hanya paket dari prefix internal K22 yang diterjemahkan.
- **`-o eth10`**: hanya paket yang keluar ke NAT1. Traffic antar-LAN (misalnya Armisael ke Lilith) keluar lewat interface internal, jadi tidak cocok dengan rule ini dan tetap membawa IP asli pengirimnya.
- **DNS**: semua node menulis `nameserver 8.8.8.8` ke `/etc/resolv.conf` (baris `up echo nameserver ...` di konfigurasi soal 2 dan 6). Query DNS ke 8.8.8.8 ikut keluar lewat MASQUERADE ini. Semua ini disiapkan sebelum node lain memasang paket (soal 7 dan 8).
- Tahap `ipt_siap` memasang iptables bila belum ada (Gendou sudah punya internet dari DHCP sejak awal). Kalau iptables bawaan tidak cocok dengan kernel GNS3, tahap ini beralih ke `iptables-legacy`.

**Pengujian:**

- Hasil `no4` di Gendou:

![alt text](assets/4/no4-gendou.png)

- `sh /root/lilith_backup.sh test4` di **Lilith**: ping `8.8.8.8` dan ping `deb.debian.org` berhasil. Nama domain ter-resolve ke `debian.map.fastlydns.net (151.101.130.132)`, membuktikan DNS bekerja.

![alt text](assets/4/test4-lilith.png)

- `sh /root/armisael_backup.sh test4` di **Armisael**: ping `8.8.8.8` dan `deb.debian.org` berhasil.

![alt text](assets/4/test4-armisael.png)

- `sh /root/gendo_backup.sh test4` di Gendou: counter rule NAT.

![alt text](assets/4/test4-gendou-counter-nat.png)

Counter MASQUERADE bernilai **8 paket**, padahal ada 12 ping ke internet. Ini sesuai cara kerja tabel `nat`: rule NAT hanya dievaluasi untuk **paket pertama setiap koneksi**. Paket berikutnya dan balasannya diterjemahkan otomatis oleh *connection tracking* (conntrack) tanpa melewati rule lagi. Jadi counter ini menghitung jumlah koneksi, yaitu sesi ping ke 8.8.8.8, sesi ping ke server Debian, dan query DNS dari Lilith dan Armisael, bukan jumlah paket ICMP.

| Pengujian | Node | Hasil |
|---|---|---|
| `ping 8.8.8.8` | Lilith | 3/3 diterima, 0% loss |
| `ping deb.debian.org` | Lilith | 3/3 diterima, 0% loss (DNS berhasil) |
| `ping 8.8.8.8` | Armisael | 3/3 diterima, 0% loss |
| `ping deb.debian.org` | Armisael | 3/3 diterima, 0% loss (DNS berhasil) |
| Counter MASQUERADE | Gendou | 8 paket / 604 byte (paket pertama tiap koneksi) |

---

### 5. Pintu depan dikunci rapat — firewall Gendou

Gendou mengunci NAT1: boleh keluar, tidak boleh dimasuki. Policy `INPUT` dan `FORWARD` diubah menjadi `DROP`, lalu hanya empat hal yang diizinkan:

- (a) balasan koneksi yang sudah ada
- (b) traffic internal ke internet
- (c) traffic antar-LAN
- (d) traffic internal ke Gendou sendiri

Loopback dan DHCP dari NAT1 juga harus tetap jalan, dan soal 2–4 tidak boleh rusak. Dijalankan di Gendou: `sh /root/gendo_backup.sh no5`.

```bash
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
```

| Rule | Chain | Fungsi |
|---|---|---|
| `-P INPUT DROP`, `-P FORWARD DROP` | policy | Semua yang tidak diizinkan dibuang, termasuk koneksi baru dari sisi NAT1 |
| `-i lo -j ACCEPT` | INPUT | Loopback tetap jalan |
| `-m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT` | INPUT dan FORWARD | **(a)** Balasan koneksi yang sudah ada. Contohnya balasan dari 8.8.8.8 untuk ping dari dalam |
| `-i eth10 -p udp --sport 67 --dport 68 -j ACCEPT` | INPUT | DHCP dari NAT1 tetap jalan (perpanjangan lease) |
| `! -i eth10 -s 192.222.0.0/16 -o eth10 -j ACCEPT` | FORWARD | **(b)** Internal ke internet |
| `! -i eth10 ! -o eth10 -s 192.222.0.0/16 -d 192.222.0.0/16 -j ACCEPT` | FORWARD | **(c)** Antar-LAN |
| `! -i eth10 -s 192.222.0.0/16 -j ACCEPT` | INPUT | **(d)** Internal ke Gendou sendiri |

Catatan desain:

- **Urutan perintah.** Policy dibuka ke `ACCEPT` dulu, chain dikosongkan, rule izin dipasang, dan baru di akhir policy diubah menjadi `DROP`. Dengan urutan ini tidak ada momen ketika semua traffic terputus.
- **`! -i eth10`** pada rule (b), (c), dan (d) memastikan paket dari sisi NAT1 yang memalsukan alamat sumber `192.222.x.x` tidak ikut lolos. Izin hanya berlaku untuk paket yang benar-benar datang dari interface internal.
- **Rule ESTABLISHED,RELATED wajib ada di FORWARD.** Tanpa rule ini, balasan dari internet (yang datang dari `eth10`) akan terkena policy DROP, sehingga ping ke 8.8.8.8 gagal walaupun permintaannya lolos.
- Gendou sendiri bebas mengirim (`OUTPUT ACCEPT`), dan balasannya diterima lewat rule (a). Karena itu `apt`/`apk` dan ping dari Gendou tetap bekerja.
- Seluruh pekerjaan soal 2–5 untuk Gendou ada di satu file (`no2`, `no3`, `no4`, `no5`). Soal meminta nama `gendo.sh`, yang isinya identik dengan [`gendo_backup.sh`](scripts/router/gendo_backup.sh). `sh /root/gendo_backup.sh all` menjalankan semuanya berurutan, misalnya setelah Gendou di-restart, karena rule iptables tidak tersimpan otomatis.

**Pengujian:**

- Hasil `no5` (`iptables -S` di Gendou):

![alt text](assets/5/no5-gendou.png)

- `test5` sesaat setelah `no5` dijalankan. Semua counter masih 0 karena belum ada traffic yang lewat:

![alt text](assets/5/test5-gendou-awal.png)

- `sh /root/armisael_backup.sh test5`: ping `8.8.8.8` dari Armisael **tetap berhasil** setelah firewall aktif. `test3` juga masih berhasil:

![alt text](assets/5/test5-test3-armisael.png)

- `test5` setelah ada traffic. Counter rule izin naik:
  - INPUT ESTABLISHED: 14 paket
  - FORWARD ESTABLISHED: 27 paket
  - (b) internal → internet: 6 paket
  - (c) antar-LAN: 3 paket

  Ini membuktikan traffic sah lolos lewat rule-rule izin. Firewall aktif, bukan sekadar tidak berpengaruh.

![alt text](assets/5/test5-gendou-counter.png)

- **Soal 2–4 tetap jalan** setelah firewall:
  - `test2` di Gendou: ke-7 link `[OK]`

![alt text](assets/5/test2-gendou-setelah-firewall.png)

  - `test3` di Armisael: Lilith, Sachiel, dan Comm-Net `[OK]`

![alt text](assets/5/test3-armisael-setelah-firewall.png)

  - `test4` di Lilith: `8.8.8.8` dan `deb.debian.org` berhasil

![alt text](assets/5/test4-lilith-setelah-firewall.png)

| Pengujian | Hasil |
|---|---|
| Policy INPUT dan FORWARD | `DROP` |
| Ping 8.8.8.8 dari Armisael | Berhasil (3/3) |
| Soal 2: link Gendou | 7/7 `[OK]` |
| Soal 3: Armisael ke Lilith, Sachiel, Comm-Net | 3/3 `[OK]` |
| Soal 4: Lilith ke internet dan DNS | Berhasil |

---

### 6. Alamat para pilot — IP statis permanen node non-router

Semua node non-router (25 host) diberi IP statis dan gateway sesuai aturan alamat di glosarium:

- Gateway adalah IP usable pertama subnet.
- Node di switch diberi IP berikutnya sesuai urutan di gambar (kiri ke kanan). Di Switch-Medic urutannya **Medic-Bay `.194`**, lalu **Pen-Pen `.195`**.

Konfigurasi disimpan lewat *Edit network configuration* (`/etc/network/interfaces`), yang dibaca GNS3 setiap kali node dinyalakan, sehingga bertahan setelah restart. Empat host di cabang Yui (Hangar-Crew, Dock-Crew, Quarters, Garden-Staff) tersambung lewat **`eth1`**, sesuai label kabel di topologi. Host lainnya memakai `eth0`.

Contoh **Unit-01** ([`config/host/Unit-01.interfaces`](config/host/Unit-01.interfaces)):

```
# Unit-01 - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.66
    netmask 255.255.255.248
    gateway 192.222.4.65
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

| Host | Interface | IP | Netmask | Gateway |
|---|---|---|---|---|
| Quarters | `eth1` | `192.222.0.2/23` | 255.255.254.0 | `192.222.0.1` |
| Comm-Net | `eth0` | `192.222.2.2/24` | 255.255.255.0 | `192.222.2.1` |
| Hangar-Crew | `eth1` | `192.222.3.2/25` | 255.255.255.128 | `192.222.3.1` |
| Sachiel | `eth0` | `192.222.3.130/26` | 255.255.255.192 | `192.222.3.129` |
| Medic-Bay | `eth0` | `192.222.3.194/27` | 255.255.255.224 | `192.222.3.193` |
| Pen-Pen | `eth0` | `192.222.3.195/27` | 255.255.255.224 | `192.222.3.193` |
| Relay-Node | `eth0` | `192.222.3.226/27` | 255.255.255.224 | `192.222.3.225` |
| Garden-Staff | `eth1` | `192.222.4.2/27` | 255.255.255.224 | `192.222.4.1` |
| Dock-Crew | `eth1` | `192.222.4.34/28` | 255.255.255.240 | `192.222.4.33` |
| Entry-Plug | `eth0` | `192.222.4.50/29` | 255.255.255.248 | `192.222.4.49` |
| Dummy-Plug | `eth0` | `192.222.4.51/29` | 255.255.255.248 | `192.222.4.49` |
| Magi-Casper | `eth0` | `192.222.4.58/29` | 255.255.255.248 | `192.222.4.57` |
| Magi-Balthasar | `eth0` | `192.222.4.59/29` | 255.255.255.248 | `192.222.4.57` |
| Magi-Melchior | `eth0` | `192.222.4.60/29` | 255.255.255.248 | `192.222.4.57` |
| Unit-01 | `eth0` | `192.222.4.66/29` | 255.255.255.248 | `192.222.4.65` |
| Unit-02 | `eth0` | `192.222.4.67/29` | 255.255.255.248 | `192.222.4.65` |
| Unit-00 | `eth0` | `192.222.4.68/29` | 255.255.255.248 | `192.222.4.65` |
| Lilith | `eth0` | `192.222.4.74/29` | 255.255.255.248 | `192.222.4.73` |
| Adam | `eth0` | `192.222.4.75/29` | 255.255.255.248 | `192.222.4.73` |
| Zeruel | `eth0` | `192.222.4.82/29` | 255.255.255.248 | `192.222.4.81` |
| Armisael | `eth0` | `192.222.4.83/29` | 255.255.255.248 | `192.222.4.81` |
| Radar-Array | `eth0` | `192.222.4.90/29` | 255.255.255.248 | `192.222.4.89` |
| Archive-Vault | `eth0` | `192.222.4.98/30` | 255.255.255.252 | `192.222.4.97` |
| Spy | `eth0` | `192.222.4.102/30` | 255.255.255.252 | `192.222.4.101` |
| Tokyo3-Core | `eth0` | `192.222.4.106/30` | 255.255.255.252 | `192.222.4.105` |

<details>
<summary><b>Konfigurasi lengkap ke-25 host (klik untuk membuka)</b></summary>

**Quarters** — [`config/host/Quarters.interfaces`](config/host/Quarters.interfaces)

```
# Quarters - K22
auto lo
iface lo inet loopback

auto eth1
iface eth1 inet static
    address 192.222.0.2
    netmask 255.255.254.0
    gateway 192.222.0.1
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Comm-Net** — [`config/host/Comm-Net.interfaces`](config/host/Comm-Net.interfaces)

```
# Comm-Net - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.2.2
    netmask 255.255.255.0
    gateway 192.222.2.1
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Hangar-Crew** — [`config/host/Hangar-Crew.interfaces`](config/host/Hangar-Crew.interfaces)

```
# Hangar-Crew - K22
auto lo
iface lo inet loopback

auto eth1
iface eth1 inet static
    address 192.222.3.2
    netmask 255.255.255.128
    gateway 192.222.3.1
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Sachiel** — [`config/host/Sachiel.interfaces`](config/host/Sachiel.interfaces)

```
# Sachiel - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.3.130
    netmask 255.255.255.192
    gateway 192.222.3.129
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Medic-Bay** — [`config/host/Medic-Bay.interfaces`](config/host/Medic-Bay.interfaces)

```
# Medic-Bay - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.3.194
    netmask 255.255.255.224
    gateway 192.222.3.193
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Pen-Pen** — [`config/host/Pen-Pen.interfaces`](config/host/Pen-Pen.interfaces)

```
# Pen-Pen - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.3.195
    netmask 255.255.255.224
    gateway 192.222.3.193
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Relay-Node** — [`config/host/Relay-Node.interfaces`](config/host/Relay-Node.interfaces)

```
# Relay-Node - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.3.226
    netmask 255.255.255.224
    gateway 192.222.3.225
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Garden-Staff** — [`config/host/Garden-Staff.interfaces`](config/host/Garden-Staff.interfaces)

```
# Garden-Staff - K22
auto lo
iface lo inet loopback

auto eth1
iface eth1 inet static
    address 192.222.4.2
    netmask 255.255.255.224
    gateway 192.222.4.1
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Dock-Crew** — [`config/host/Dock-Crew.interfaces`](config/host/Dock-Crew.interfaces)

```
# Dock-Crew - K22
auto lo
iface lo inet loopback

auto eth1
iface eth1 inet static
    address 192.222.4.34
    netmask 255.255.255.240
    gateway 192.222.4.33
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Entry-Plug** — [`config/host/Entry-Plug.interfaces`](config/host/Entry-Plug.interfaces)

```
# Entry-Plug - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.50
    netmask 255.255.255.248
    gateway 192.222.4.49
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Dummy-Plug** — [`config/host/Dummy-Plug.interfaces`](config/host/Dummy-Plug.interfaces)

```
# Dummy-Plug - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.51
    netmask 255.255.255.248
    gateway 192.222.4.49
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Magi-Casper** — [`config/host/Magi-Casper.interfaces`](config/host/Magi-Casper.interfaces)

```
# Magi-Casper - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.58
    netmask 255.255.255.248
    gateway 192.222.4.57
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Magi-Balthasar** — [`config/host/Magi-Balthasar.interfaces`](config/host/Magi-Balthasar.interfaces)

```
# Magi-Balthasar - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.59
    netmask 255.255.255.248
    gateway 192.222.4.57
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Magi-Melchior** — [`config/host/Magi-Melchior.interfaces`](config/host/Magi-Melchior.interfaces)

```
# Magi-Melchior - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.60
    netmask 255.255.255.248
    gateway 192.222.4.57
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Unit-01** — [`config/host/Unit-01.interfaces`](config/host/Unit-01.interfaces)

```
# Unit-01 - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.66
    netmask 255.255.255.248
    gateway 192.222.4.65
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Unit-02** — [`config/host/Unit-02.interfaces`](config/host/Unit-02.interfaces)

```
# Unit-02 - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.67
    netmask 255.255.255.248
    gateway 192.222.4.65
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Unit-00** — [`config/host/Unit-00.interfaces`](config/host/Unit-00.interfaces)

```
# Unit-00 - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.68
    netmask 255.255.255.248
    gateway 192.222.4.65
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Lilith** — [`config/host/Lilith.interfaces`](config/host/Lilith.interfaces)

```
# Lilith - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.74
    netmask 255.255.255.248
    gateway 192.222.4.73
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Adam** — [`config/host/Adam.interfaces`](config/host/Adam.interfaces)

```
# Adam - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.75
    netmask 255.255.255.248
    gateway 192.222.4.73
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Zeruel** — [`config/host/Zeruel.interfaces`](config/host/Zeruel.interfaces)

```
# Zeruel - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.82
    netmask 255.255.255.248
    gateway 192.222.4.81
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Armisael** — [`config/host/Armisael.interfaces`](config/host/Armisael.interfaces)

```
# Armisael - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.83
    netmask 255.255.255.248
    gateway 192.222.4.81
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Radar-Array** — [`config/host/Radar-Array.interfaces`](config/host/Radar-Array.interfaces)

```
# Radar-Array - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.90
    netmask 255.255.255.248
    gateway 192.222.4.89
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Archive-Vault** — [`config/host/Archive-Vault.interfaces`](config/host/Archive-Vault.interfaces)

```
# Archive-Vault - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.98
    netmask 255.255.255.252
    gateway 192.222.4.97
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Spy** — [`config/host/Spy.interfaces`](config/host/Spy.interfaces)

```
# Spy - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.102
    netmask 255.255.255.252
    gateway 192.222.4.101
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

**Tokyo3-Core** — [`config/host/Tokyo3-Core.interfaces`](config/host/Tokyo3-Core.interfaces)

```
# Tokyo3-Core - K22
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.222.4.106
    netmask 255.255.255.252
    gateway 192.222.4.105
    up echo nameserver 8.8.8.8 > /etc/resolv.conf
```

</details>

Script host juga menyediakan tahap `no6`, yang menulis file yang sama dari shell lalu langsung menerapkannya ([`unit-01_backup.sh`](scripts/host/unit-01_backup.sh)):

```bash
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
```

**Pengujian** — `sh /root/unit-01_backup.sh test6` di Unit-01 menampilkan `ip -br a`, `ip route`, isi `/etc/network/interfaces`, lalu ping ke gateway:

![alt text](assets/6/test6-unit01.png)

Node Unit-01 lalu di-**Stop** dan di-**Start** ulang di GNS3, dan `test6` dijalankan lagi tanpa konfigurasi tambahan apa pun. IP `192.222.4.66/29` dan default route ke `192.222.4.65` (Misato) tetap ada, dan ping ke gateway berhasil. Artinya konfigurasi benar-benar permanen:

![alt text](assets/6/test6-unit01-setelah-restart.png)

Pada output terlihat teks `resolv.confPING` yang menyambung. Ini hanya soal tampilan: file `/etc/network/interfaces` dari GNS3 tidak diakhiri baris baru, sehingga output `ping` berikutnya tercetak di baris yang sama.

| Pengujian | Sebelum restart | Setelah restart |
|---|---|---|
| IP `eth0` Unit-01 | `192.222.4.66/29` | `192.222.4.66/29` |
| Default route | via `192.222.4.65` | via `192.222.4.65` |
| Ping gateway | 3/3 diterima | 3/3 diterima |

---

### 7. Membangunkan MAGI — iptables, netcat-traditional, dan listener

Casper, Balthasar, dan Melchior di Switch-Terminal diaktifkan dulu, sedangkan urusan keamanan dibahas di soal berikutnya. Di setiap MAGI dipasang `iptables` dan `netcat-traditional` lewat `/root/<nama>_backup.sh`, lalu listener dinyalakan sesuai glosarium:

- **Casper**: TCP 5000
- **Balthasar**: TCP 5000 dan 5001
- **Melchior**: TCP 5000

Ketiga MAGI memakai image **debinet**, karena `netcat-traditional` adalah paket Debian.

Dijalankan:

```bash
sh /root/magi-casper_backup.sh no7       # di Magi-Casper
sh /root/magi-balthasar_backup.sh no7    # di Magi-Balthasar
sh /root/magi-melchior_backup.sh no7     # di Magi-Melchior
```

Potongan script ([`magi-balthasar_backup.sh`](scripts/host/magi-balthasar_backup.sh); variabel `PORTS="5000 5001"`):

```bash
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
```

Penjelasan:

- `pkg_install iptables netcat-traditional` menjalankan `apt-get install`. Paket diunduh lewat NAT Gendou (soal 4), dan nama mirror di-resolve lewat DNS 8.8.8.8.
- `update-alternatives --set nc /bin/nc.traditional` memastikan perintah `nc` memang menunjuk ke netcat-traditional. Output `[v1.10-50]` adalah penanda versi netcat-traditional.
- Listener dijalankan dalam loop `while true; do nc -l -p <port> ...; done`, karena netcat biasa berhenti setelah satu koneksi selesai. Dengan loop, listener tetap hidup untuk pengujian berikutnya. Pesan yang masuk ditambahkan ke `/root/pesan-<port>.log`.
- `ss -ltn` di akhir membuktikan port sudah dalam status `LISTEN`.

**Hasil `no7`:**

- Magi-Casper (port 5000 LISTEN):

![alt text](assets/7/no7-casper.png)

- Magi-Balthasar (port 5000 dan 5001 LISTEN):

![alt text](assets/7/no7-balthasar.png)

- Magi-Melchior (port 5000 LISTEN):

![alt text](assets/7/no7-melchior.png)

**Pengujian dari Lilith** — `sh /root/lilith_backup.sh test7` mengirim satu pesan ke setiap listener ([`lilith_backup.sh`](scripts/host/lilith_backup.sh)):

```bash
kirim() { # kirim <ip> <port> <nama> : kirim satu pesan lewat nc
  t0=$(date +%s)
  echo "Halo $3, ini pesan dari $(hostname) ke port $2" | nc -w 3 "$1" "$2"; rc=$?
  t1=$(date +%s)
  echo "  -> $3 $1:$2  exit=$rc  durasi=$((t1-t0))s"
}

test7() {
  echo "== Uji soal 7: Lilith mengirim pesan ke MAGI"
  kirim 192.222.4.58 5000 "Magi-Casper"
  kirim 192.222.4.59 5000 "Magi-Balthasar"
  kirim 192.222.4.59 5001 "Magi-Balthasar"
  kirim 192.222.4.60 5000 "Magi-Melchior"
}
```

![alt text](assets/7/test7-lilith.png)

Keempat pengiriman selesai dengan `exit=0`. Durasi 3 detik itu normal. `nc` busybox di Lilith (`-w 3`) menunggu sampai 3 detik setelah pesan terkirim untuk membaca balasan, karena listener di sisi MAGI tidak menutup koneksi duluan. Pesannya sendiri sudah sampai sejak awal, seperti terlihat di log penerima.

**Pesan yang diterima** — `sh /root/magi-<nama>_backup.sh show7` di tiap MAGI menampilkan isi `/root/pesan-<port>.log`:

![alt text](assets/7/show7-casper.png)
![alt text](assets/7/show7-balthasar.png)
![alt text](assets/7/show7-melchior.png)

| Pengirim | Tujuan | Exit code | Pesan diterima |
|---|---|---|---|
| Lilith | Magi-Casper `192.222.4.58:5000` | 0 | `Halo Magi-Casper, ini pesan dari Lilith ke port 5000` |
| Lilith | Magi-Balthasar `192.222.4.59:5000` | 0 | `Halo Magi-Balthasar, ini pesan dari Lilith ke port 5000` |
| Lilith | Magi-Balthasar `192.222.4.59:5001` | 0 | `Halo Magi-Balthasar, ini pesan dari Lilith ke port 5001` |
| Lilith | Magi-Melchior `192.222.4.60:5000` | 0 | `Halo Magi-Melchior, ini pesan dari Lilith ke port 5000` |

---

### 8. Mengenali kondisi normal — layanan Pen-Pen dan Tokyo3-Core

Sebelum dilindungi, Pen-Pen dan Tokyo3-Core harus melayani dulu agar kondisi normalnya diketahui:

- Port 80 dijawab `Welcome to {hostname}`.
- Port 8080 di Tokyo3-Core dijawab `syifa imutz`.
- Port yang tidak dilayani, misalnya 22, harus langsung gagal, bukan menggantung.

Dijalankan:

```bash
sh /root/pen-pen_backup.sh no8        # di Pen-Pen
sh /root/tokyo3-core_backup.sh no8    # di Tokyo3-Core
```

Potongan script ([`tokyo3-core_backup.sh`](scripts/host/tokyo3-core_backup.sh)):

```bash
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
```

Penjelasan:

- Server berjalan dalam loop `echo "<jawaban>" | nc -l -p <port>`. Setiap ada koneksi masuk, `nc` mengirim teks jawaban lalu menutup koneksi, dan loop langsung membuka listener baru.
- Jawaban port 80 memakai `$(hostname)`, sehingga Pen-Pen menjawab `Welcome to Pen-Pen` dan Tokyo3-Core menjawab `Welcome to Tokyo3-Core`.
- Pen-Pen dan Tokyo3-Core memakai image alpinet. `nc` di sana adalah OpenBSD netcat, sehingga muncul peringatan bahwa `netcat-traditional` tidak tersedia. Itu tidak berpengaruh, karena soal 8 tidak mewajibkan netcat-traditional. `iptables` tetap terpasang lewat `apk` untuk soal 14–16.

**Hasil `no8`:**

![alt text](assets/8/no8-pen-pen.png)
![alt text](assets/8/no8-tokyo3-core.png)

**Pengujian dari Lilith** — `sh /root/lilith_backup.sh test8`:

```bash
ambil() { # ambil <ip> <port> <nama> : sambung dan tampilkan jawaban server
  echo "== nc $1 $2  ($3)"
  t0=$(date +%s)
  nc -w 3 "$1" "$2" </dev/null; rc=$?
  t1=$(date +%s)
  echo "   exit=$rc  durasi=$((t1-t0))s"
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
```

![alt text](assets/8/test8-lilith.png)

Karena `nc` busybox di Lilith tidak mencetak pesan error (sesuai glosarium), buktinya memakai **exit code** dan **durasi**:

| Tujuan | Jawaban | Exit code | Durasi | Status |
|---|---|---|---|---|
| Pen-Pen `192.222.3.195:80` | `Welcome to Pen-Pen` | 0 | 0 s | Dilayani |
| Tokyo3-Core `192.222.4.106:80` | `Welcome to Tokyo3-Core` | 0 | 0 s | Dilayani |
| Tokyo3-Core `192.222.4.106:8080` | `syifa imutz` | 0 | 0 s | Dilayani |
| Pen-Pen `192.222.3.195:22` | – | 1 | 0 s | Langsung ditolak |
| Tokyo3-Core `192.222.4.106:22` | – | 1 | 0 s | Langsung ditolak |

Port 22 gagal **seketika** (durasi 0 detik, jauh di bawah batas `-w 3`), bukan menggantung. Tidak ada program yang mendengarkan di port 22, dan belum ada firewall yang membuang paketnya. Kernel tujuan langsung membalas paket `SYN` dari Lilith dengan **`RST`** (*connection refused*), sehingga `nc` langsung keluar dengan exit code 1. Seandainya paketnya di-`DROP` oleh firewall, tidak ada balasan sama sekali, dan `nc` baru menyerah setelah timeout 3 detik. Perbedaan "langsung ditolak" dan "menggantung" ini menjadi acuan kondisi normal untuk soal-soal firewall berikutnya.

---

**Babak 2 — Sabotase dan Hantu MAGI**

Soal 9, 10, dan 12 diawali dengan menjalankan script perusak dari asisten (`break_routing.sh`, `break_nat.sh`, `break_fw.sh`) tanpa membaca isinya. Karena itu setiap soal dikerjakan dengan pola yang sama:

1. Jalankan script perusak di node sasaran.
2. Tunjukkan gejalanya dari host yang mengeluh.
3. Jalankan tahap **`diag`** di node sasaran. Tahap ini memeriksa kondisi node (forwarding, tabel routing, `ip rule`, rule `iptables`) dan mencetak `[OK]` atau `[RUSAK]` beserta alasannya. Semua penyebab ditemukan dari keadaan node, bukan dari isi script perusak.
4. Jalankan tahap **`no`** untuk memperbaiki semua penyebab. Perbaikannya tidak memakai nilai yang di-*hardcode* dari script perusak: yang dihapus adalah semua rute khusus, `ip rule` tambahan, atau rule NAT yang memang tidak boleh ada.
5. Buktikan dengan pengujian yang diminta soal.

Script perusak disimpan apa adanya di [`scripts/sabotase/`](scripts/sabotase/) sebagai arsip.

---

### 9. Jalur belakang diutak-atik — Shigeru

Tengah malam ada laporan bahwa jalur di sekitar Shigeru diutak-atik. Lilith (Switch-Dogma) tidak mendapat jawaban dari Armisael (Switch-Monolith), padahal Armisael masih bisa ping gateway-nya sendiri. `break_routing.sh` dijalankan di Shigeru, lalu harus dibuktikan Lilith bisa ping Armisael kembali.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Kondisi awal | Lilith | `sh /root/lilith_backup.sh test9` |
| 2. Sabotase | Shigeru | `sh /root/break_routing.sh` |
| 3. Gejala | Armisael | `sh /root/armisael_backup.sh test9` |
| 4. Gejala | Lilith | `sh /root/lilith_backup.sh test9` |
| 5. Diagnosis | Shigeru | `sh /root/shigeru_backup.sh diag9` |
| 6. Perbaikan | Shigeru | `sh /root/shigeru_backup.sh no9` |
| 7. Bukti | Lilith | `sh /root/lilith_backup.sh test9` |
| 8. Bukti | Armisael | `sh /root/armisael_backup.sh test9` |

**Kondisi awal** — sebelum sabotase, Lilith bisa ping Armisael (`192.222.4.83`):

![alt text](assets/9/sebelum-lilith.png)

`ttl=60` berarti balasan Armisael (TTL awal 64) melewati tepat 4 router: Shigeru, Gendou, Fuyutsuki, dan Toji. Ini jalur yang benar sesuai routing soal 3.

**Sabotase** di Shigeru:

![alt text](assets/9/break-routing.png)

**Gejala** — persis seperti laporan di soal. Armisael masih bisa ping gateway Shigeru (`192.222.4.81`), tapi tidak bisa ping Lilith. Dari arah Lilith, ping ke Armisael juga 100% loss:

![alt text](assets/9/gejala-armisael.png)
![alt text](assets/9/gejala-lilith.png)

**Diagnosis** — tahap `diag9` di Shigeru ([`shigeru_backup.sh`](scripts/router/shigeru_backup.sh)):

```bash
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
```

![alt text](assets/9/diag9-rusak.png)

Ditemukan **empat** penyebab:

| No | Temuan | Seharusnya | Akibat |
|---|---|---|---|
| 1 | `ip_forward = 0` | `1` | Shigeru berhenti menjadi router: paket yang bukan untuk dirinya tidak diteruskan ke interface lain. |
| 2 | `default via 192.222.4.170 dev eth0` (ke Makoto) | `via 192.222.4.129 dev eth1` (ke Gendou) | Semua tujuan di luar rute spesifik dikirim ke Makoto, padahal default route Makoto sendiri mengarah balik ke Shigeru. Paket berputar Shigeru ↔ Makoto sampai TTL habis. |
| 3 | `blackhole 192.222.4.72/29` | tidak ada | Semua paket ke Switch-Dogma (subnet Lilith) dibuang diam-diam oleh Shigeru. |
| 4 | `ip rule 90: from all iif eth2 lookup 100`, isi table 100 `unreachable default` | hanya aturan bawaan (`local`, `main`, `default`) | Semua paket yang **masuk dari eth2** (Switch-Monolith) dan bukan untuk Shigeru sendiri ditolak. |

Bagian "simulasi keputusan routing" memakai `ip route get` untuk menanyakan langsung ke kernel ke mana sebuah paket akan dikirim. Ketiga jawabannya cocok dengan temuan di atas:

- **`Shigeru -> Lilith : RTNETLINK answers: Invalid argument`** — kernel menjawab `Invalid argument` untuk tujuan yang jatuh ke rute **blackhole**. Ini bukti rute blackhole `192.222.4.72/29` aktif.
- **`Armisael -> Lilith : RTNETLINK answers: Host is unreachable`** — paket dari `192.222.4.83` yang masuk lewat eth2 dicocokkan oleh `ip rule` prioritas 90, lalu dicari di table 100 yang isinya hanya `unreachable default`.
- **`Shigeru -> 8.8.8.8 : via 192.222.4.170 dev eth0`** — default route sudah dibelokkan ke Makoto.

Baris `[OK] rute Switch-Radar 192.222.4.88/29 via Makoto ada` menunjukkan rute statis soal 3 tidak disentuh.

**Perbaikan** — tahap `no9`:

```bash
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
```

Penjelasan:

- `ip_forward` dikembalikan ke `1`, dan default route dipasang ulang ke Gendou dengan `ip route replace`.
- Rute khusus dicari berdasarkan **tipenya** (`blackhole`, `unreachable`, `prohibit`, `throw`) lalu dihapus satu per satu. Router NERV tidak pernah membutuhkan rute jenis ini, jadi semua yang ditemukan pasti sisa sabotase.
- Setiap `ip rule` selain tiga aturan bawaan (prioritas 0, 32766, 32767) dihapus, lalu tabel yang dirujuknya dikosongkan.
- Rute `192.222.4.88/29` via Makoto dipasang ulang dengan `ip route replace`, sekadar memastikan rute soal 3 tetap ada.
- Di akhir, `diag9` dijalankan lagi sebagai bukti.

![alt text](assets/9/no9.png)

Semua pemeriksaan menjadi `[OK]`. Simulasi `ip route get` sekarang menunjukkan paket dari Armisael ke Lilith dan paket ke `8.8.8.8` keluar lewat `192.222.4.129 dev eth1` (Gendou).

**Bukti** — Lilith bisa ping Armisael kembali, dan Armisael bisa ping gateway maupun Lilith:

![alt text](assets/9/test9-lilith.png)
![alt text](assets/9/test9-armisael.png)

| Pengujian | Sebelum sabotase | Setelah sabotase | Setelah `no9` |
|---|---|---|---|
| Lilith → Armisael | 3/3 diterima, ttl=60 | 0/3 diterima | 3/3 diterima, ttl=60 |
| Armisael → gateway Shigeru | – | `[OK]` | `[OK]` |
| Armisael → Lilith | – | `[GAGAL]` | `[OK]` |

**Kenapa Armisael masih bisa ping gateway-nya sendiri?**

- Paket ke `192.222.4.81` (alamat milik Shigeru) dicocokkan oleh tabel `local` pada aturan prioritas **0**, yang diperiksa **sebelum** aturan prioritas 90 yang menuju table 100. Paket itu langsung diterima Shigeru dan tidak perlu diteruskan, jadi `ip_forward = 0` juga tidak berpengaruh.
- Balasannya dibuat oleh Shigeru sendiri (jalur OUTPUT), bukan paket yang masuk dari eth2, sehingga tidak terkena `iif eth2`. Balasan keluar lewat rute *connected* ke Switch-Monolith, yang tidak disentuh sabotase.

**Kenapa Lilith tidak mendapat jawaban?** Ada empat penghalang berlapis, dan **masing-masing sendirian sudah cukup** untuk memutus komunikasi. Karena itu keempatnya harus diperbaiki:

1. Permintaan dari Lilith sampai ke Shigeru lewat eth1, tapi `ip_forward = 0` membuat Shigeru tidak meneruskannya ke Switch-Monolith.
2. Kalaupun diteruskan, balasan Armisael masuk lewat eth2 dan terkena `ip rule` → table 100 → `unreachable`.
3. Kalaupun aturan itu hilang, tabel main punya `blackhole 192.222.4.72/29`, sehingga balasan ke subnet Lilith dibuang.
4. Kalaupun blackhole dihapus, Shigeru tidak punya rute spesifik ke `192.222.4.72/29` (subnet itu memang dijangkau lewat default route ke Gendou), sehingga balasan mengikuti default route yang sudah dibelokkan ke Makoto dan berputar sampai TTL habis.

---

### 10. Para pilot terkunci di dalam — Misato dan Gendou

Unit-01, Unit-02, dan Unit-00 di Switch-Cage tidak bisa ping `8.8.8.8`, padahal Spy di Switch-Intel baik-baik saja dan ping dari Cage ke Lilith normal. `break_nat.sh` dijalankan di Misato dan di Gendou (file yang sama, dijalankan di masing-masing node).

| Langkah | Node | Perintah |
|---|---|---|
| 1. Sabotase | Misato | `sh /root/break_nat.sh` |
| 2. Sabotase | Gendou | `sh /root/break_nat.sh` |
| 3. Gejala | Unit-01 | `sh /root/unit-01_backup.sh test10` |
| 4. Pembanding | Spy | `sh /root/spy_backup.sh test10` |
| 5. Diagnosis | Misato | `sh /root/misato_backup.sh diag10` |
| 6. Diagnosis | Gendou | `sh /root/gendo_backup.sh diag10` |
| 7. Perbaikan 1 | Misato | `sh /root/misato_backup.sh no10` |
| 8. Masih gagal | Unit-01 | `sh /root/unit-01_backup.sh test10` |
| 9. Diagnosis ulang | Gendou | `sh /root/gendo_backup.sh diag10` |
| 10. Perbaikan 2 | Gendou | `sh /root/gendo_backup.sh no10` |
| 11. Bukti | Unit-01 | `sh /root/unit-01_backup.sh test10` |
| 12. Bukti counter | Gendou | `sh /root/gendo_backup.sh test10` |

Langkah 7–9 sengaja memperbaiki Misato lebih dulu. Tujuannya membuktikan bahwa penyebabnya **lebih dari satu**: setelah Misato beres, Unit-01 masih gagal karena penyebab kedua di Gendou.

**Sabotase:**

![alt text](assets/10/break-nat-misato.png)
![alt text](assets/10/break-nat-gendou.png)

**Gejala** — Unit-01 gagal ke `8.8.8.8` tapi berhasil ke Lilith, sedangkan Spy tetap bisa ke `8.8.8.8`. Jadi routing internal sehat, dan masalahnya hanya pada traffic Cage yang keluar ke internet:

![alt text](assets/10/gejala-unit01.png)
![alt text](assets/10/gejala-spy.png)

**Diagnosis di Misato** — router selain Gendou tidak boleh punya rule penerjemahan alamat ([`misato_backup.sh`](scripts/router/misato_backup.sh)):

```bash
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
```

![alt text](assets/10/diag10-misato.png)

Ditemukan rule `-s 192.222.4.64/29 ! -d 192.222.0.0/16 -o eth1 -j SNAT --to-source 172.31.99.1`: traffic Cage yang menuju luar prefix internal diganti alamat sumbernya menjadi `172.31.99.1`. Counter-nya 1 paket (84 byte) walaupun Unit-01 mengirim 3 ping. Ini wajar, karena tabel `nat` hanya dilewati **paket pertama** sebuah koneksi; paket berikutnya langsung memakai terjemahan yang tersimpan di *conntrack*.

**Diagnosis di Gendou** — MASQUERADE harus berlaku untuk seluruh prefix internal tanpa pengecualian ([`gendo_backup.sh`](scripts/router/gendo_backup.sh)):

```bash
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
```

![alt text](assets/10/diag10-gendou.png)

Ditemukan rule `-s 192.222.4.64/29 -o eth10 -j RETURN` di **urutan 1**, di depan MASQUERADE. Ada dua angka penting di sini:

- Counter `RETURN` masih **0**. Paket Unit-01 tidak cocok dengan rule ini karena alamat sumbernya sudah diganti Misato menjadi `172.31.99.1`.
- `Chain FORWARD (policy DROP 3 packets, 252 bytes)`. Angka ini persis **3 ping × 84 byte** dari Unit-01. Paket bersumber `172.31.99.1` tidak cocok dengan rule izin FORWARD soal 5 (`-s 192.222.0.0/16`), sehingga dibuang oleh policy DROP.

Jadi penyebab pertama (di Misato) **menutupi** penyebab kedua (di Gendou): paketnya sudah dibuang sebelum sempat sampai ke rule RETURN.

**Perbaikan 1 di Misato** — semua rule SNAT/MASQUERADE di Misato dihapus:

```bash
no10() { # hapus semua penerjemahan alamat di Misato
  echo "== Soal 10: perbaikan NAT di Misato"
  command -v iptables >/dev/null 2>&1 || { echo "   iptables tidak ada, tidak ada yang perlu diperbaiki"; return 0; }
  iptables -t nat -S POSTROUTING | grep -E -- '-j (SNAT|MASQUERADE)' | sed 's/^-A/-D/' | while read -r r; do
    iptables -t nat $r && echo "   hapus: iptables -t nat $r"
  done
  echo; diag10
}
```

![alt text](assets/10/no10-misato.png)

**Unit-01 masih gagal**, dan diagnosis ulang di Gendou menunjukkan penyebab kedua sekarang aktif:

![alt text](assets/10/test10-unit01-setelah-misato.png)
![alt text](assets/10/diag10-gendou-return.png)

Counter `RETURN` naik dari **0 ke 1**, sedangkan counter policy DROP di FORWARD tetap 3. Artinya paket Unit-01 sekarang membawa alamat aslinya (`192.222.4.66`), lolos firewall FORWARD, tapi keluar dari chain POSTROUTING lewat `RETURN` **sebelum** sampai ke MASQUERADE. Paket pergi ke NAT1 dengan alamat sumber privat `192.222.4.66`. Jaringan di luar Gendou tidak tahu jalan kembali ke alamat itu, sehingga balasannya tidak pernah datang.

**Perbaikan 2 di Gendou** — semua pengecualian `RETURN`/`ACCEPT` di nat POSTROUTING dihapus, lalu tahap `no4` dijalankan ulang untuk memastikan MASQUERADE soal 4 ada:

```bash
no10() { # hapus pengecualian, pastikan MASQUERADE soal 4 ada
  echo "== Soal 10: perbaikan NAT di Gendou"
  nat_if || return 1
  iptables -t nat -S POSTROUTING | grep -E -- '-j (RETURN|ACCEPT)' | sed 's/^-A/-D/' | while read -r r; do
    iptables -t nat $r && echo "   hapus: iptables -t nat $r"
  done
  no4 >/dev/null
  echo; diag10
}
```

![alt text](assets/10/no10-gendou.png)

**Bukti** — Unit-01 berhasil ping `8.8.8.8` dan tetap bisa ping Lilith. Counter MASQUERADE di Gendou naik dari 38 ke 39 (satu koneksi ping baru yang diterjemahkan):

![alt text](assets/10/test10-unit01.png)
![alt text](assets/10/test10-gendou.png)

| Tahap | Misato SNAT | Gendou RETURN | Gendou MASQUERADE | Gendou FORWARD policy DROP | Unit-01 → 8.8.8.8 |
|---|---|---|---|---|---|
| Setelah sabotase | ada, 1 paket | ada, 0 paket | 38 | 3 paket / 252 byte | gagal |
| Setelah `no10` Misato | dihapus | ada, **1 paket** | 38 | 3 paket (tetap) | gagal |
| Setelah `no10` Gendou | dihapus | dihapus | **39** | 3 paket (tetap) | **berhasil** |

**Kenapa Cage terdampak tapi Intel tidak?** Kedua rule sabotase hanya mencocokkan alamat sumber **`192.222.4.64/29`**, yaitu Switch-Cage (Unit-01, Unit-02, Unit-00). Spy beralamat `192.222.4.102` di Switch-Intel, jadi tidak cocok dengan keduanya dan tetap di-MASQUERADE normal oleh Gendou.

**Kenapa ping dari Cage ke Lilith tetap normal?**

- Rule di Misato punya `! -d 192.222.0.0/16`, sehingga tujuan internal dikecualikan.
- Rule di Gendou punya `-o eth10`, sehingga hanya berlaku untuk paket yang keluar ke NAT1.
- Traffic antar-LAN tidak cocok dengan keduanya, jadi tetap membawa alamat asli dan dirutekan seperti biasa.

**Di router mana alamat sumber diterjemahkan?** **Hanya di Gendou**, oleh rule soal 4:

```
iptables -t nat -A POSTROUTING -s 192.222.0.0/16 -o eth10 -j MASQUERADE
```

Alamat sumber internal diganti dengan IP DHCP `eth10` Gendou (`192.168.122.177`). Gendou adalah satu-satunya router yang terhubung ke NAT1, jadi hanya di sanalah penerjemahan dibutuhkan. Router lain, termasuk Misato, tidak boleh punya rule NAT.

---

### 11. Casper harus jadi hantu — Magi-Casper

Tidak ada perangkat lain yang boleh mem-ping Casper, termasuk yang satu switch. Casper sendiri tetap boleh mem-ping siapa saja, dan layanan TCP 5000 Casper tetap hidup.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang | Magi-Casper | `sh /root/magi-casper_backup.sh no11` |
| 2. Bukti | Magi-Balthasar | `sh /root/magi-balthasar_backup.sh test11` |
| 3. Bukti | Lilith | `sh /root/lilith_backup.sh test11` |
| 4. Bukti | Magi-Casper | `sh /root/magi-casper_backup.sh test11` |

Potongan script ([`magi-casper_backup.sh`](scripts/host/magi-casper_backup.sh)):

```bash
no11() { # Casper jadi hantu: echo-request masuk dibuang diam-diam (DROP, bukan REJECT)
  echo "== Soal 11: Casper menjadi hantu"
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  iptables -C INPUT -p icmp --icmp-type echo-request -j DROP 2>/dev/null \
    || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j DROP
  echo; iptables -S
}
```

![alt text](assets/11/no11-casper.png)

Penjelasan:

- **Rule dipasang di Casper sendiri** (*host-based*), bukan di router Fuyutsuki. Balthasar berada di Switch-Terminal yang sama dengan Casper, sehingga ping-nya sampai ke Casper langsung lewat switch tanpa melewati router mana pun. Hanya Casper yang pasti melihat semua ping yang ditujukan kepadanya.
- **Hanya `echo-request` (ICMP type 8) yang dibuang.** Balasan untuk ping milik Casper sendiri adalah `echo-reply` (type 0), jadi tetap diterima, dan Casper tetap bisa mem-ping siapa saja.
- **`DROP`, bukan `REJECT`.** REJECT membalas dengan pesan ICMP *port unreachable*, dan balasan itu justru membuktikan Casper ada. Dengan DROP pengirim tidak mendapat jawaban apa pun, seolah-olah alamat itu kosong.
- **`-C ... || -I INPUT 1`**: rule dicek dulu agar tidak dobel kalau tahap ini dijalankan ulang, lalu disisipkan di urutan pertama agar tidak didahului rule lain.
- TCP 5000 tidak disentuh, jadi layanan MAGI dari soal 7 tetap hidup.

**Bukti dari Balthasar dan Lilith** — ping ke Casper gagal, tapi pesan ke TCP 5000 Casper tetap terkirim (`exit=0`):

![alt text](assets/11/test11-balthasar.png)
![alt text](assets/11/test11-lilith.png)

Durasi `nc` di Balthasar lebih lama (6 detik) karena netcat-traditional tetap menunggu setelah pesan terkirim, sebab listener Casper tidak pernah membalas atau menutup koneksi. Yang menentukan adalah `exit=0`, dan pesannya memang sampai, terbukti di log Casper pada soal 12.

**Bukti dari Casper** — Casper tetap bisa ping Balthasar dan Lilith, counter rule DROP naik, dan port 5000 tetap `LISTEN`:

![alt text](assets/11/test11-casper.png)

Counter rule `icmptype 8 DROP` menunjukkan 7 paket / 588 byte (7 × 84 byte). Ping yang gagal tadi memang dibuang oleh rule ini, bukan hilang di jalan.

| Pengujian | Hasil | Status |
|---|---|---|
| Magi-Balthasar → Casper (ping) | 0/3 diterima | Ditolak (sesuai soal) |
| Lilith → Casper (ping) | 0/3 diterima | Ditolak (sesuai soal) |
| Casper → Magi-Balthasar (ping) | 2/2 diterima | `[OK]` |
| Casper → Lilith (ping) | 2/2 diterima | `[OK]` |
| Balthasar dan Lilith → Casper TCP 5000 | `exit=0` | Layanan tetap hidup |

---

### 12. Teknisi yang kelewat semangat — Magi-Casper

Seorang teknisi menjalankan script *hardening* di Casper lalu pulang tanpa mengecek. Paginya Casper tidak bisa ping `8.8.8.8` dan tidak bisa `apt-get update`, dan Unit-00 tidak bisa menyambung ke TCP 5000 Casper. Ping ke Casper tetap ditolak, dan itu memang benar. Casper harus diperbaiki **tanpa membatalkan tujuan hardening**: Casper tetap menolak semua lalu lintas masuk yang tidak diizinkan, dan policy INPUT tetap DROP.

Soal ini dikerjakan **setelah soal 11**, karena `break_fw.sh` ikut menghapus rule soal 11.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Sabotase | Magi-Casper | `sh /root/break_fw.sh` |
| 2. Diagnosis dan gejala | Magi-Casper | `sh /root/magi-casper_backup.sh diag12` |
| 3. Gejala | Unit-00 | `sh /root/unit-00_backup.sh test12` |
| 4. Perbaikan | Magi-Casper | `sh /root/magi-casper_backup.sh no12` |
| 5. Bukti | Magi-Casper | `sh /root/magi-casper_backup.sh test12` |
| 6. Bukti | Unit-00 | `sh /root/unit-00_backup.sh test12` |
| 7. Bukti pesan masuk | Magi-Casper | `sh /root/magi-casper_backup.sh show7` |
| 8. Ping tetap ditolak | Lilith | `sh /root/lilith_backup.sh test11` |

**Sabotase:**

![alt text](assets/12/break-fw.png)

**Diagnosis** — tahap `diag12` menampilkan `iptables -S`, memeriksa setiap rule, lalu menguji gejalanya langsung:

```bash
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
```

![alt text](assets/12/diag12-rusak.png)

Policy `INPUT DROP` adalah tujuan hardening, jadi dipertahankan (`[OK]`). Masalahnya ada pada **empat** rule yang salah atau hilang:

| No | Temuan | Akibat |
|---|---|---|
| 1 | Tidak ada rule `ESTABLISHED,RELATED` | Dengan policy INPUT DROP, semua **balasan** untuk koneksi yang dibuka Casper sendiri (balasan ping, jawaban DNS, respons HTTP mirror apt) dianggap lalu lintas masuk yang tidak diizinkan, lalu dibuang. |
| 2 | `-A INPUT -p icmp -j DROP` | Membuang **semua** ICMP yang masuk, termasuk `echo-reply` untuk ping milik Casper. Soal hanya meminta ping **ke** Casper ditolak, jadi cukup `--icmp-type echo-request`. |
| 3 | `-A OUTPUT -p udp --dport 53 -j DROP` | Query DNS Casper tidak pernah keluar, sehingga `apt-get update` gagal me-resolve `deb.debian.org`. |
| 4 | Tidak ada `ACCEPT` untuk TCP 5000 | SYN dari Unit-00 ke layanan MAGI terkena policy DROP. |

Gejalanya terkonfirmasi: `ping 8.8.8.8` dan resolusi DNS `deb.debian.org` sama-sama `GAGAL`. Penyebab 1 bertumpuk dengan penyebab 2 dan 3: kalau hanya rule ICMP dan DNS yang dibetulkan, ping dan apt **tetap** gagal karena balasannya masih dibuang policy DROP.

**Gejala dari Unit-00:**

![alt text](assets/12/gejala-unit00.png)

`nc` ke port 5000 gagal dengan `exit=1` setelah **3 detik** (batas `-w 3`). Bandingkan dengan port 22 di soal 8 yang gagal dalam **0 detik**:

| Kasus | Exit code | Durasi | Yang terjadi |
|---|---|---|---|
| Soal 8, port 22 tanpa listener | 1 | 0 s | Kernel tujuan membalas SYN dengan **RST**, jadi `nc` langsung tahu ditolak. |
| Soal 12, port 5000 kena policy DROP | 1 | 3 s | SYN dibuang diam-diam, tidak ada balasan apa pun, jadi `nc` menunggu sampai timeout. |

**Perbaikan** — tahap `no12` menyusun ulang firewall Casper dari awal:

```bash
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
```

![alt text](assets/12/no12.png)

Penjelasan urutan rule:

1. `-i lo -j ACCEPT` — lalu lintas lokal (loopback) selalu diizinkan.
2. `ESTABLISHED,RELATED -j ACCEPT` — balasan untuk koneksi yang dibuka Casper sendiri diterima. Rule ini yang memulihkan ping ke luar, DNS, dan `apt-get`. Lalu lintas **baru** dari luar tetap harus lolos rule berikutnya atau dibuang policy DROP.
3. `--icmp-type echo-request -j DROP` — rule soal 11 dipasang kembali, sehingga ping ke Casper tetap ditolak.
4. `-p tcp --dport 5000 -j ACCEPT` — satu-satunya layanan yang dibuka, yaitu layanan MAGI dari soal 7.
5. Chain OUTPUT dikosongkan dan policy OUTPUT tetap `ACCEPT`, sehingga blokir DNS keluar hilang.

Yang dibuka hanya tiga hal (loopback, balasan koneksi milik Casper, dan TCP 5000). Policy INPUT tetap `DROP`, jadi tujuan hardening tidak dibatalkan.

**Bukti di Casper** — ping `8.8.8.8` berhasil dan `apt-get update` selesai dengan `exit=0`:

![alt text](assets/12/test12-casper.png)

Counter rule `ESTABLISHED,RELATED` sudah 15 paket / 2064 byte: itulah balasan ping, jawaban DNS, dan respons HTTP mirror apt yang sebelumnya dibuang.

**Bukti dari Unit-00** — pesan ke TCP 5000 berhasil (`exit=0`), sedangkan ping ke Casper tetap ditolak:

![alt text](assets/12/test12-unit00.png)

**Pesan masuk di Casper** — `show7` menampilkan isi `/root/pesan-5000.log`:

![alt text](assets/12/show7-casper.png)

Pesan dari Unit-00 hanya muncul **sekali**, yaitu dari percobaan setelah `no12`. Percobaan sebelum perbaikan tidak pernah sampai ke listener. Baris Lilith dan Balthasar berasal dari pengujian soal 7 dan 11.

**Ping dari Lilith tetap ditolak**, sedangkan TCP 5000 tetap bisa dipakai:

![alt text](assets/12/test11-lilith-setelah.png)

| Pengujian | Setelah sabotase | Setelah `no12` |
|---|---|---|
| Casper → `8.8.8.8` (ping) | GAGAL | 3/3 diterima |
| Casper `apt-get update` | GAGAL (DNS) | `exit=0` |
| Unit-00 → Casper TCP 5000 | `exit=1`, 3 s | `exit=0` |
| Unit-00 → Casper (ping) | ditolak | tetap ditolak |
| Lilith → Casper (ping) | ditolak | tetap ditolak |
| Policy INPUT | DROP | **tetap DROP** |

Firewall Casper tidak tersimpan otomatis. Kalau Casper di-restart, jalankan lagi `no7` (listener) lalu `no12`; `no12` sudah mencakup rule soal 11.

---

**Babak 3 — Mengamankan MAGI dan Zona Sensitif**

> **Catatan pemulihan.** GNS3 dari asisten ikut mati setiap kali VPN kampus terputus. Yang bertahan hanya isi Edit network configuration (IP, rute, forwarding, DNS) dan folder `/root`. Rule iptables, listener `nc`, dan paket yang dipasang dengan apt/apk ikut hilang. Sebelum soal 13, keadaan soal 4–12 dipulihkan dengan urutan berikut (tanpa script perusak, karena kerusakan soal 9, 10, dan 12 juga ikut hilang):
>
> | Urutan | Node | Perintah | Memulihkan |
> |---|---|---|---|
> | 1 | Gendou | `sh /root/gendo_backup.sh no5` | Soal 4 dan 5 (`no5` menjalankan `no4` lebih dulu) |
> | 2 | Magi-Casper | `no7`, lalu `no12` | Soal 7, 11, dan 12 |
> | 3 | Magi-Balthasar, Magi-Melchior | `no7` | Soal 7 |
> | 4 | Pen-Pen, Tokyo3-Core | `no8` | Soal 8 |
>
> Gendou dijalankan paling awal karena `no7` dan `no8` mengunduh paket lewat NAT Gendou.

---

### 13. Brankas Balthasar — Magi-Balthasar

Balthasar menyimpan seluruh data Geofront, tapi terlalu banyak yang bisa mengetuk pintunya. Hanya **Casper dan semua Pilot** yang boleh menyambung ke TCP 5000 dan 5001. Node lain, termasuk yang satu switch, harus **langsung ditolak** di kedua port itu, bukan dibiarkan menggantung sampai timeout. Lalu lintas lain tidak boleh terganggu, dan Balthasar tetap harus bisa ping 8.8.8.8.

Menurut glosarium, Pilot adalah Unit-01, Unit-02, Unit-00, dan Sachiel. Jadi yang diizinkan:

| Node | IP |
|---|---|
| Magi-Casper | `192.222.4.58` |
| Unit-01 | `192.222.4.66` |
| Unit-02 | `192.222.4.67` |
| Unit-00 | `192.222.4.68` |
| Sachiel | `192.222.3.130` |

| Langkah | Node | Perintah |
|---|---|---|
| 1. Kondisi awal | Lilith | `sh /root/lilith_backup.sh test13` |
| 2. Pasang | Magi-Balthasar | `sh /root/magi-balthasar_backup.sh no13` |
| 3. Bukti Pilot | Unit-01 | `sh /root/unit-01_backup.sh test13` |
| 4. Bukti Pilot | Sachiel | `sh /root/sachiel_backup.sh test13` |
| 5. Bukti Casper | Magi-Casper | `sh /root/magi-casper_backup.sh test13` |
| 6. Bukti ditolak | Lilith | `sh /root/lilith_backup.sh test13` |
| 7. Bukti ditolak (satu switch) | Magi-Melchior | `sh /root/magi-melchior_backup.sh test13` |
| 8. Counter, ping, listener | Magi-Balthasar | `sh /root/magi-balthasar_backup.sh test13` |
| 9. Pesan yang masuk | Magi-Balthasar | `sh /root/magi-balthasar_backup.sh show7` |

**Kondisi awal** — sebelum rule dipasang, Lilith masih bisa mengirim pesan ke kedua port Balthasar (`exit=0`):

![alt text](assets/13/sebelum-lilith.png)

**Pemasangan** — tahap `no13` ([`magi-balthasar_backup.sh`](scripts/host/magi-balthasar_backup.sh)). Daftar IP yang diizinkan disimpan di variabel `IZIN13="192.222.4.58 192.222.4.66 192.222.4.67 192.222.4.68 192.222.3.130"`:

```bash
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
```

![alt text](assets/13/no13.png)

Penjelasan:

- **Rule dipasang di Balthasar sendiri** (*host-based*). Casper dan Melchior berada di Switch-Terminal yang sama dengan Balthasar, sehingga paket mereka sampai langsung lewat switch tanpa melewati Fuyutsuki. Firewall di router tidak akan pernah melihat paket itu.
- **Chain khusus `BRANKAS`.** Hanya paket TCP ke port 5000 dan 5001 yang dilompatkan ke chain ini (`-m multiport --dports 5000,5001`). Semua paket lain, termasuk balasan ping 8.8.8.8 dan balasan DNS/apt, tidak pernah masuk ke `BRANKAS` dan tetap mengikuti policy INPUT `ACCEPT`. Dengan begitu lalu lintas lain tidak terganggu.
- **`ACCEPT` sebelum `REJECT`.** iptables berhenti di rule pertama yang cocok, jadi Casper dan Pilot diterima sebelum sempat sampai ke rule penolakan.
- **IP tepat (`/32`), bukan subnet.** Subnet Cage `192.222.4.64/29` juga berisi gateway Misato (`192.222.4.65`), yang bukan Pilot.
- **`REJECT --reject-with tcp-reset`, bukan `DROP`.** Balthasar membalas SYN dari node lain dengan **RST**, sama seperti port yang memang tertutup (port 22 di soal 8). `nc` pengirim langsung gagal dalam 0 detik. Dengan DROP, pengirim akan menggantung sampai timeout, seperti Unit-00 di soal 12 sebelum diperbaiki, dan itu justru dilarang soal.
- **Aman dijalankan ulang.** `no13` mengosongkan `BRANKAS` lalu mengisinya lagi, dan menghapus semua lompatan lama ke `BRANKAS` sebelum memasang satu yang baru, sehingga rule tidak pernah dobel.

**Bukti yang diizinkan** — Unit-01, Sachiel, dan Casper berhasil ke kedua port (`exit=0`):

![alt text](assets/13/test13-unit01.png)
![alt text](assets/13/test13-sachiel.png)
![alt text](assets/13/test13-casper.png)

Durasi 3 detik di Unit-01 dan Sachiel itu normal: `nc` menunggu batas `-w 3` setelah pesan terkirim, karena listener tidak menutup koneksi duluan (sama seperti soal 7). Casper memakai netcat-traditional yang menunggu lebih lama (6 detik), sama seperti Balthasar di soal 11. Balasan Balthasar bisa masuk ke Casper berkat rule `ESTABLISHED,RELATED` dari soal 12.

**Bukti yang ditolak** — Lilith dan Melchior (satu switch dengan Balthasar) ditolak **seketika** (`exit=1`, durasi 0 detik). netcat-traditional di Melchior dijalankan dengan `-v`, sehingga pesan `Connection refused` tercetak. Baris `inverse host lookup failed` hanya berarti Melchior tidak bisa mencari nama untuk IP Balthasar, dan tidak berpengaruh:

![alt text](assets/13/test13-lilith.png)
![alt text](assets/13/test13-melchior.png)

**Counter, ping, dan listener di Balthasar:**

![alt text](assets/13/test13-balthasar.png)

- `REJECT` = **4 paket**, yaitu satu SYN per percobaan: Lilith ke 5000 dan 5001, Melchior ke 5000 dan 5001.
- `ACCEPT` untuk Casper (`.58`), Unit-01 (`.66`), dan Sachiel (`3.130`) masing-masing 10 paket (dua koneksi). Unit-02 dan Unit-00 0 paket karena tidak ikut diuji.
- Lompatan ke `BRANKAS` = 34 paket = 30 + 4, cocok dengan jumlah keduanya.
- Ping ke `8.8.8.8` berhasil 3/3, dan port 5000 serta 5001 tetap `LISTEN`.

**Pesan yang masuk** — `show7` (log dikosongkan saat `no7` dijalankan ulang di awal sesi):

![alt text](assets/13/show7-balthasar.png)

Pesan dari Lilith hanya ada satu per port, yaitu dari langkah 1 **sebelum** rule dipasang. Setelah `no13`, pesan yang masuk hanya dari Unit-01, Sachiel, dan Magi-Casper. Pesan Lilith (langkah 6) dan Melchior tidak pernah sampai ke listener.

| Pengirim | Port 5000 | Port 5001 | Durasi | Status |
|---|---|---|---|---|
| Lilith (sebelum `no13`) | `exit=0` | `exit=0` | 3 s | Masih terbuka |
| Unit-01 (Pilot) | `exit=0` | `exit=0` | 3 s | Diizinkan |
| Sachiel (Pilot) | `exit=0` | `exit=0` | 3 s | Diizinkan |
| Magi-Casper | `exit=0` | `exit=0` | 6 s | Diizinkan |
| Lilith (setelah `no13`) | `exit=1` | `exit=1` | **0 s** | Ditolak seketika |
| Magi-Melchior (satu switch) | `exit=1`, `Connection refused` | `exit=1`, `Connection refused` | **0 s** | Ditolak seketika |
| Balthasar → `8.8.8.8` (ping) | – | – | – | 3/3 diterima, tidak terganggu |

Firewall Balthasar tidak tersimpan otomatis. Kalau Balthasar di-restart, jalankan lagi `no7` lalu `no13`.

---

### 14. Jam kunjungan sang pinguin — Pen-Pen

Pen-Pen hanya boleh dihubungi sesuai jadwal. Jadwal berlaku untuk **ping dan TCP 80** ke Pen-Pen, dari mana pun asalnya, dan jam komputer tidak boleh diubah.

| Kelompok | Node | Jadwal |
|---|---|---|
| Pilot | Unit-01 `.4.66`, Unit-02 `.4.67`, Unit-00 `.4.68`, Sachiel `.3.130` | 08.00–16.00 WIB, hanya Senin–Jumat |
| Staf Geofront | Lilith `.4.74`, Adam `.4.75` | 17.00–23.00 WIB, setiap hari |
| Terduga Dummy System | Entry-Plug `.4.50`, Dummy-Plug `.4.51`, Spy `.4.102` | Tidak pernah, selalu ditolak |
| Lainnya | semua node lain | Bebas |

Jadwal disimpan sebagai variabel di **awal** script Pen-Pen ([`pen-pen_backup.sh`](scripts/host/pen-pen_backup.sh)), ditulis dalam WIB persis seperti tabel soal:

```sh
PILOT_START="08:00"
PILOT_STOP="16:00"
PILOT_DAYS="Mon,Tue,Wed,Thu,Fri"
STAF_START="17:00"
STAF_STOP="23:00"
```

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang jadwal resmi | Pen-Pen | `sh /root/pen-pen_backup.sh no14` |
| 2. Kondisi A: ubah jadwal agar cocok | Pen-Pen | `sh /root/pen-pen_backup.sh jadwal14 PILOT_START=17:00 PILOT_STOP=23:59 STAF_START=17:00 STAF_STOP=23:59` |
| 3. Uji | Unit-01, Lilith, Spy | `sh /root/<nama>_backup.sh test14` |
| 4. Counter | Pen-Pen | `sh /root/pen-pen_backup.sh test14` |
| 5. Kondisi B: ubah jadwal agar tidak cocok | Pen-Pen | `sh /root/pen-pen_backup.sh jadwal14 PILOT_START=08:00 PILOT_STOP=10:00 STAF_START=10:00 STAF_STOP=12:00` |
| 6. Uji | Unit-01, Lilith, Spy | `sh /root/<nama>_backup.sh test14` |
| 7. Counter | Pen-Pen | `sh /root/pen-pen_backup.sh test14` |
| 8. Kembali ke jadwal resmi | Pen-Pen | `sh /root/pen-pen_backup.sh jadwal14 asli` |

**Konversi WIB ke UTC** — `-m time` membandingkan dengan jam UTC, sedangkan WIB = UTC+7. Fungsi `jendela` mengubah jadwal WIB menjadi jendela UTC:

```bash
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
```

- Jam dikurangi 7 jam (25200 detik). 08.00–16.00 WIB menjadi `01:00:00–08:59:59` UTC, dan 17.00–23.00 WIB menjadi `10:00:00–15:59:59` UTC.
- Batas akhir dikurangi 1 detik, karena `--timestop` bersifat inklusif, padahal "sampai 16.00" berarti tepat pukul 16.00 sudah tutup.
- Kalau jadwal dimulai sebelum 07.00 WIB, jamnya mundur melewati tengah malam UTC, jadi **harinya juga mundur satu**. Contohnya 06.00–09.00 WIB Senin menjadi `23:00:00–23:59:59` UTC **Minggu** ditambah `00:00:00–01:59:59` UTC Senin. Fungsi ini memecahnya otomatis menjadi dua rule. Jadwal resmi tidak mengalami ini, karena 08.00 WIB = 01.00 UTC di hari yang sama.

**Pemasangan** — tahap `no14` dan fungsi `izin_jadwal`:

```bash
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
```

![alt text](assets/14/no14.png)

Penjelasan:

- **Rule dipasang di Pen-Pen sendiri**, karena jadwal berlaku "dari mana pun asalnya", termasuk dari node yang satu switch dengan Pen-Pen (paketnya tidak lewat router).
- **Hanya dua jenis paket yang diperiksa**: `echo-request` masuk dan TCP port 80 masuk. Keduanya dilompatkan ke chain `JADWAL14`. Ping yang dikirim Pen-Pen sendiri dan layanan lain (misalnya listener port 9000 untuk soal 17) tidak terpengaruh.
- **Isi chain `JADWAL14` dari atas:**
  1. Terduga Dummy → `TOLAK14`.
  2. Setiap Pilot → `ACCEPT` dengan `-m time --timestart --timestop --weekdays`, lalu `TOLAK14` untuk waktu di luar itu.
  3. Setiap Staf → `ACCEPT` dengan `-m time` tanpa `--weekdays` (setiap hari), lalu `TOLAK14`.
  4. `RETURN` untuk Lainnya, sehingga mereka kembali ke policy INPUT `ACCEPT` (bebas).
- **`TOLAK14` memakai REJECT**: TCP dibalas RST, ping dibalas `icmp-admin-prohibited`. Pengirim langsung tahu ditolak (`Packet filtered`, `nc` gagal 0 detik), tidak tertukar dengan jaringan putus.
- **Aman dijalankan ulang**: kedua chain dikosongkan lalu diisi lagi, dan lompatan lama di INPUT dihapus sebelum dipasang yang baru.

**Mengubah variabel untuk uji** — tahap `jadwal14` mengedit baris variabel di awal script (pakai `sed` ke file script itu sendiri), menampilkan isinya, lalu menjalankan ulang `no14`. Jam komputer tidak disentuh sama sekali:

```bash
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
```

**Kondisi A — jadwal cocok dengan jam sekarang** (Pilot dan Staf 17.00–23.59 WIB):

![alt text](assets/14/jadwal-cocok.png)
![alt text](assets/14/cocok-unit01.png)
![alt text](assets/14/cocok-lilith.png)
![alt text](assets/14/cocok-spy.png)
![alt text](assets/14/cocok-penpen.png)

Unit-01 dan Lilith diterima: ping 3/3 dan TCP 80 dijawab `Welcome to Pen-Pen`. Spy tetap ditolak. Counter di Pen-Pen mengonfirmasi rule yang bekerja:

- `ACCEPT` berjadwal untuk `.4.66` (Unit-01) dan `.4.74` (Lilith) masing-masing **7 paket** = 3 ping + 4 paket koneksi TCP (SYN, ACK, FIN, ACK). Semua paket TCP ke port 80 melewati chain ini, bukan hanya paket pertama.
- `TOLAK14` untuk `.4.102` (Spy) **4 paket** = 3 ping + 1 SYN.

**Kondisi B — jadwal tidak cocok** (Pilot 08.00–10.00, Staf 10.00–12.00 WIB):

![alt text](assets/14/jadwal-tidak.png)
![alt text](assets/14/tidak-unit01.png)
![alt text](assets/14/tidak-lilith.png)
![alt text](assets/14/tidak-spy.png)
![alt text](assets/14/tidak-penpen.png)

Ketiga penguji ditolak: ping `Packet filtered` dan TCP 80 `exit=1` dalam 0 detik. Counter menunjukkan `ACCEPT` berjadwal tetap 0, sedangkan `TOLAK14` untuk `.4.66`, `.4.74`, dan `.4.102` masing-masing naik **4 paket** (3 ping + 1 SYN).

**Kembali ke jadwal resmi:**

![alt text](assets/14/jadwal-asli.png)

| Node | Kondisi A (jadwal cocok) | Kondisi B (jadwal tidak cocok) |
|---|---|---|
| Unit-01 (Pilot) | ping 3/3, TCP 80 `Welcome to Pen-Pen` (`exit=0`) | ping `Packet filtered`, TCP 80 `exit=1`, 0 s |
| Lilith (Staf) | ping 3/3, TCP 80 `Welcome to Pen-Pen` (`exit=0`) | ping `Packet filtered`, TCP 80 `exit=1`, 0 s |
| Spy (Dummy) | ping `Packet filtered`, TCP 80 `exit=1`, 0 s | ping `Packet filtered`, TCP 80 `exit=1`, 0 s |

**Catatan: iptables membaca jam node, bukan jam laptop.** Percobaan pertama kondisi A memakai jadwal 18.00–23.59 WIB, karena jam laptop saat itu sudah 18.34. Hasilnya Unit-01 dan Lilith justru ditolak. Ternyata jam server GNS3 tertinggal sekitar 40 menit: `test14` di Pen-Pen mencetak `17:54:33 WIB = 10:54:33 UTC`, sehingga jendela `11:00:00–16:58:59` UTC memang belum mulai. Counter-nya membuktikan rule bekerja dengan benar: `ACCEPT` berjadwal 0 paket, dan `TOLAK14` untuk Unit-01 dan Lilith yang naik.

![alt text](assets/14/catatan-jam-node.png)

Karena jam komputer tidak boleh diubah, jadwal uji digeser mengikuti jam node (mulai 17.00), dan hasilnya sesuai harapan. Baris `jam sekarang` di `test14` Pen-Pen dipakai sebagai acuan.

Firewall Pen-Pen tidak tersimpan otomatis. Kalau GNS3 mati, jalankan lagi `no8` lalu `no14`. Variabel jadwal tetap tersimpan, karena script ada di `/root`.

---

### 15. Banjir ping di pusat komando — Tokyo3-Core

Tokyo3-Core hanya boleh menjawab **maksimal 5 ping per detik** (nilai L di glosarium), dan kelebihannya dibuang. Aturan ini tidak boleh mengganggu ping di bawah batas, dan tidak boleh membatasi ping yang dikirim Tokyo3-Core sendiri. Soal juga meminta urutan rule dan jenis paketnya diperiksa.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh no15` |
| 2. Nolkan counter | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh reset15` |
| 3. Ping rapat, jeda 3 detik, lalu ping biasa | Lilith | `sh /root/lilith_backup.sh test15` |
| 4. Counter dan ping milik sendiri | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh test15` |

**Pemasangan** — tahap `no15` ([`tokyo3-core_backup.sh`](scripts/host/tokyo3-core_backup.sh)), dengan `BATAS15="5/second"` dan `BURST15=5` di awal blok soal 15:

```bash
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
```

![alt text](assets/15/no15.png)

`iptables -S` mencetak `--limit 5/sec` tanpa `--limit-burst`, karena 5 adalah nilai bawaan burst sehingga tidak ditampilkan. Output `reset15` menunjukkan nilai lengkapnya: `limit: avg 5/sec burst 5`.

Penjelasan:

- **Jenis paket: hanya `echo-request` (ICMP type 8).** Ping yang **masuk** ke Tokyo3-Core adalah echo-request, dan itu yang dibatasi. Saat Tokyo3-Core sendiri mem-ping node lain, paket yang kembali ke Tokyo3-Core adalah **`echo-reply` (type 0)**, sehingga tidak cocok dengan rule ini. Kalau rule ditulis `-p icmp` saja, balasan untuk ping milik Tokyo3-Core ikut terbuang.
- **Chain INPUT.** Ping ke Tokyo3-Core adalah paket untuk Tokyo3-Core sendiri. Membatasi OUTPUT akan mengenai ping yang dikirim Tokyo3-Core, sedangkan FORWARD tidak pernah dilewati karena Tokyo3-Core bukan router.
- **Urutan: lompatan ke `BANJIR15` dipasang di urutan 1 INPUT** (`-I INPUT 1`). Kalau ada rule `ACCEPT` lain di atasnya, misalnya `-p icmp -j ACCEPT` atau `ESTABLISHED`, ping sudah diterima sebelum sampai ke pembatas, dan batasnya tidak pernah bekerja.
- **`limit` lalu `DROP`.** Modul `limit` bekerja seperti ember token: isinya 5 token (`--limit-burst 5`), terisi lagi 5 token per detik (`--limit 5/second`), dan setiap ping memakai satu token. Selama ada token, ping cocok dengan rule `ACCEPT` dan dijawab. Kalau token habis, ping jatuh ke rule berikutnya, `DROP`, dan dibuang tanpa jawaban.
- **Aman dijalankan ulang.** Chain dikosongkan lalu diisi lagi, dan lompatan lama dihapus sebelum dipasang yang baru.

**Counter dinolkan sebelum pengujian:**

![alt text](assets/15/reset15.png)

**Pengujian dari Lilith** — ping rapat 10 ping per detik × 50, jeda 3 detik, lalu ping biasa 1 per detik × 5:

```bash
test15() {
  echo "== Uji soal 15 dari Lilith ke Tokyo3-Core (192.222.4.106)"
  echo "-- 1) ping rapat: 10 ping/detik (-i 0.1 -c 50), sebagian harus hilang"
  ping -i 0.1 -c 50 -q 192.222.4.106
  echo; echo "-- jeda 3 detik supaya jatah limit terisi lagi"; sleep 3
  echo "-- 2) ping biasa: 1 ping/detik, semuanya harus berhasil"
  ping -c 5 192.222.4.106
}
```

![alt text](assets/15/test15-lilith.png)

- **Ping rapat: 30 dari 50 diterima (40% loss).** Angka ini sesuai perhitungan ember token. 5 ping pertama lolos dari isi awal ember. Selama sekitar 5 detik pengiriman (`time 5078ms`), ember terisi lagi 5 × 5 = 25 token. Jadi 5 + 25 = **30** dijawab, dan sisanya **20** dibuang.
- **Ping biasa: 5/5 diterima (0% loss).** Jeda 3 detik membuat ember terisi penuh lagi, dan 1 ping per detik jauh di bawah batas, sehingga tokennya tidak pernah habis.

**Counter dan ping milik Tokyo3-Core sendiri:**

```bash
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
```

![alt text](assets/15/test15-tokyo3.png)

- Rule `DROP` = **20 paket**, sama persis dengan jumlah ping yang hilang di Lilith.
- Rule `ACCEPT` = **35 paket** = 30 ping rapat yang dijawab + 5 ping biasa.
- Lompatan di INPUT = 55 = 50 + 5, yaitu semua echo-request dari Lilith.
- Tokyo3-Core mem-ping Lilith sendiri dengan rapat (`-i 0.1 -c 30`): **30/30 diterima, 0% loss**. Counter `BANJIR15` **tidak berubah** (tetap 35 dan 20). Balasan untuk ping milik Tokyo3-Core adalah echo-reply, jadi tidak pernah masuk ke pembatas.

| Pengujian | Hasil | Status |
|---|---|---|
| Lilith → Tokyo3-Core, ping rapat `-i 0.1 -c 50` | 30/50 diterima, 40% loss | Kelebihan dibuang |
| Counter `DROP` di Tokyo3-Core | 0 → 20 | Sama dengan jumlah ping yang hilang |
| Lilith → Tokyo3-Core, ping biasa `-c 5` setelah jeda 3 detik | 5/5 diterima | Tidak terganggu |
| Tokyo3-Core → Lilith, ping rapat `-i 0.1 -c 30` | 30/30 diterima, counter tidak berubah | Ping milik sendiri tidak dibatasi |

Firewall Tokyo3-Core tidak tersimpan otomatis. Kalau GNS3 mati, jalankan lagi `no8` lalu `no15`.

---

### 16. Pencuri yang mencoba setiap pintu — Tokyo3-Core

Dummy-Plug (`192.222.4.51`, Switch-Lab) mengetuk port sensitif Tokyo3-Core satu per satu. Setiap koneksi TCP dari Dummy-Plug ke port **22, 23, dan 3306** harus **dicatat** di log dengan prefix `SCAN-NERV:`, lalu **ditolak seketika** ("pintunya dibanting"). Port 80 dan 8080 tetap bisa diakses, dan klien lain tidak boleh terganggu. Karena log kernel sering tidak terlihat di container, buktinya memakai counter rule pencatatan.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh no16` |
| 2. Nolkan counter | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh reset16` |
| 3. Pencuri mengetuk | Dummy-Plug | `sh /root/dummy-plug_backup.sh test16` |
| 4. Counter naik | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh test16` |
| 5. Klien lain | Lilith | `sh /root/lilith_backup.sh test16` |
| 6. Counter tetap | Tokyo3-Core | `sh /root/tokyo3-core_backup.sh test16` |

**Pemasangan** — tahap `no16` ([`tokyo3-core_backup.sh`](scripts/host/tokyo3-core_backup.sh)), dengan `PENCURI16=192.222.4.51` dan `PORT16="22,23,3306"`:

```bash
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
```

![alt text](assets/16/no16.png)

Penjelasan:

- **Chain `SCAN16`: LOG dulu, baru REJECT.** Target `LOG` tidak menghentikan pemeriksaan: setelah dicatat, paket lanjut ke rule berikutnya, yaitu `REJECT`. Kalau urutannya dibalik, `REJECT` menghentikan pemeriksaan sehingga paket tidak pernah sampai ke LOG.
- **Prefix `"SCAN-NERV: "`** sesuai soal (huruf besar, diakhiri titik dua). Spasi di belakangnya hanya supaya isi log tidak menempel dengan prefix.
- **`--reject-with tcp-reset` = pintu dibanting.** Tokyo3-Core membalas SYN dengan RST, sehingga `nc` pengirim langsung gagal. Dengan DROP, `nc` akan menggantung sampai timeout.
- **`--syn` = satu catatan per koneksi.** Hanya paket pembuka koneksi yang dicocokkan; `iptables -S` menuliskannya sebagai `--tcp-flags FIN,SYN,RST,ACK SYN`. Setiap percobaan tercatat tepat sekali.
- **Hanya Dummy-Plug ke tiga port itu** (`-s 192.222.4.51 ... -m multiport --dports 22,23,3306`) yang masuk ke `SCAN16`. Port 80/8080 dan klien lain tidak cocok, sehingga tidak tersentuh.
- **Tidak bentrok dengan soal 15.** Lompatan `BANJIR15` hanya untuk ICMP echo-request, sedangkan `SCAN16` hanya untuk TCP. Keduanya ada di INPUT tanpa saling menghalangi.
- **Aman dijalankan ulang**: chain dikosongkan lalu diisi lagi, dan lompatan lama dihapus sebelum dipasang yang baru.

**Counter dinolkan sebelum pengujian:**

![alt text](assets/16/reset16.png)

**Pengujian dari Dummy-Plug** — `nc -w 3` ke setiap port, mencetak jawaban, exit code, dan durasi:

```bash
ketuk16() { # ketuk16 <port> : nc -w 3 ke Tokyo3-Core, cetak jawaban, exit code, durasi
  t0=$(date +%s)
  jawab=$(nc -w 3 192.222.4.106 $1 </dev/null 2>/dev/null); rc=$?
  t1=$(date +%s)
  echo "  -> Tokyo3-Core:$1  exit=$rc  durasi=$((t1-t0))s  ${jawab:+jawaban: $jawab}"
}

test16() {
  echo "== Uji soal 16 dari Dummy-Plug: 22/23/3306 ditolak seketika (dicatat), 80/8080 berhasil"
  for p in 22 23 3306 80 8080; do ketuk16 $p; done
}
```

![alt text](assets/16/test16-dummy.png)

Port 22, 23, dan 3306 ditolak seketika (`exit=1`, 0 detik). Port 80 dijawab `Welcome to Tokyo3-Core` dan port 8080 dijawab `syifa imutz` (`exit=0`). Durasi `1s` di port 8080 hanya efek pembulatan, karena `date +%s` dihitung per detik penuh.

**Counter setelah Dummy-Plug mengetuk:**

![alt text](assets/16/test16-tokyo3-dummy.png)

- Lompatan ke `SCAN16` di INPUT, `LOG`, dan `REJECT` masing-masing **3 paket** (180 byte = 3 × 60 byte paket SYN): satu untuk setiap port sensitif.
- Bagian log kernel kosong. Di container, pesan dari target `LOG` biasanya tidak sampai ke buffer kernel yang bisa dibaca node, karena pencatatan dari *network namespace* selain milik host dimatikan secara bawaan. Karena itu, sesuai soal, bukti pencatatannya adalah counter rule `LOG` yang naik.

**Klien lain (Lilith) tidak terganggu:**

![alt text](assets/16/test16-lilith.png)
![alt text](assets/16/test16-tokyo3-lilith.png)

- Lilith tetap dijawab di port 80 dan 8080.
- Counter `SCAN16` **tetap 3**. Percobaan Lilith tidak dicatat sebagai pencurian.
- Lilith juga mendapat `exit=1` di port 22, 23, dan 3306, tapi itu karena **memang tidak ada layanan** di port tersebut (kernel membalas RST, sama seperti soal 8), bukan karena rule soal 16. Buktinya, paket Lilith dihitung di counter policy `ACCEPT` chain INPUT (naik dari 38 ke 49 paket), bukan di `SCAN16`.

| Penguji | 22 | 23 | 3306 | 80 | 8080 | Counter `LOG` |
|---|---|---|---|---|---|---|
| Dummy-Plug | `exit=1`, 0 s | `exit=1`, 0 s | `exit=1`, 0 s | `Welcome to Tokyo3-Core` | `syifa imutz` | 0 → **3** |
| Lilith | `exit=1`, 0 s (tak ada layanan) | `exit=1`, 0 s | `exit=1`, 0 s | `Welcome to Tokyo3-Core` | `syifa imutz` | tetap **3** |

Firewall Tokyo3-Core tidak tersimpan otomatis. Kalau GNS3 mati, jalankan lagi `no8`, `no15`, lalu `no16`.

---

### 17. Sihir hitam di jalur paket — Fuyutsuki

Paket dari Casper ke Zeruel tidak pernah sampai ke Zeruel, karena ada router yang diam-diam mengalihkannya: router yang menjadi gateway Switch-Terminal, yaitu **Fuyutsuki**. Gendo menyuruh meniru router itu. Di Fuyutsuki, setiap koneksi **TCP** dari Magi-Casper (`192.222.4.58`) ke Zeruel (`192.222.4.82`) dialihkan supaya sampai di **Pen-Pen** (`192.222.3.195`). Casper tidak boleh sadar: balasan yang ia terima harus tetap terlihat datang dari Zeruel. Ping tidak dialihkan.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang DNAT | Fuyutsuki | `sh /root/fuyutsuki_backup.sh no17` |
| 2. Listener 9000 | Pen-Pen, Zeruel | `sh /root/<nama>_backup.sh dengar17` |
| 3. Kirim pesan dan ping | Magi-Casper | `sh /root/magi-casper_backup.sh test17` |
| 4. Counter dan conntrack | Fuyutsuki | `sh /root/fuyutsuki_backup.sh test17` |
| 5. Pesan yang diterima | Pen-Pen, Zeruel | `sh /root/<nama>_backup.sh show17` |
| 6. Pembanding | Lilith, lalu Zeruel | `sh /root/lilith_backup.sh test17`, lalu `show17` di Zeruel |

**Pemasangan** — tahap `no17` ([`fuyutsuki_backup.sh`](scripts/router/fuyutsuki_backup.sh)), dengan `CASPER17=192.222.4.58`, `ZERUEL17=192.222.4.82`, `PENPEN17=192.222.3.195`, dan `IF_TERMINAL=eth0` (interface Fuyutsuki ke Switch-Terminal):

```bash
no17() { # alihkan diam-diam setiap koneksi TCP Casper -> Zeruel ke Pen-Pen (DNAT)
  echo "== Soal 17: sihir hitam di Fuyutsuki (TCP $CASPER17 -> $ZERUEL17 dialihkan ke $PENPEN17)"
  { command -v iptables >/dev/null && command -v conntrack >/dev/null; } || paket >/dev/null
  ipt_fix || { echo "  !! iptables tidak bisa dipakai"; return 1; }
  while iptables -t nat -D PREROUTING -i $IF_TERMINAL -s $CASPER17 -d $ZERUEL17 -p tcp -j DNAT --to-destination $PENPEN17 2>/dev/null; do :; done
  iptables -t nat -A PREROUTING -i $IF_TERMINAL -s $CASPER17 -d $ZERUEL17 -p tcp -j DNAT --to-destination $PENPEN17
  echo; iptables -t nat -S PREROUTING
  echo "   conntrack: $(conntrack --version 2>&1 | head -n 1)"
}
```

![alt text](assets/17/no17.png)

Penjelasan:

- **DNAT di tabel `nat`, chain `PREROUTING`.** Alamat tujuan harus diganti **sebelum** Fuyutsuki memutuskan rute. Setelah tujuannya menjadi Pen-Pen, paket dirutekan ke arah Pen-Pen (lewat Gendou), bukan ke Shigeru dan Zeruel.
- **Pencocokan yang sempit:**
  - `-i eth0`: paket masuk dari sisi Switch-Terminal.
  - `-s 192.222.4.58`: hanya dari Casper.
  - `-d 192.222.4.82`: hanya yang menuju Zeruel.
  - `-p tcp`: hanya TCP, sehingga **ping (ICMP) tidak dialihkan**.
  - Port tidak ditulis di `--to-destination`, jadi port tujuan tetap sama (9000 ke 9000) dan aturan ini berlaku untuk setiap port TCP.
- **Kenapa Casper tidak sadar.** Conntrack di Fuyutsuki mencatat terjemahannya. Saat balasan Pen-Pen (`src=192.222.3.195`) kembali lewat Fuyutsuki, alamat sumbernya otomatis dikembalikan menjadi `192.222.4.82` (*un-DNAT*). Ini berhasil karena balasan Pen-Pen ke Casper pasti lewat Fuyutsuki, satu-satunya jalan ke Switch-Terminal. Firewall Casper soal 12 juga menerima balasan itu sebagai `ESTABLISHED`, karena di mata Casper koneksinya memang dengan Zeruel.
- `no17` memasang `iptables` dan `conntrack` sendiri kalau belum ada, dan menghapus rule lama sebelum memasangnya lagi, sehingga tidak dobel.

**Listener port 9000 di Pen-Pen dan Zeruel** — tahap `dengar17`, yang sama di kedua node ([`pen-pen_backup.sh`](scripts/host/pen-pen_backup.sh), [`zeruel_backup.sh`](scripts/host/zeruel_backup.sh)):

```bash
dengar17() { # listener TCP 9000, pesan masuk -> /root/pesan-9000.log
  pkill -f "PORT-9000;" 2>/dev/null; pkill -f "nc -l -p 9000" 2>/dev/null
  : > /root/pesan-9000.log
  nohup sh -c ": PORT-9000; while true; do nc -l -p 9000 </dev/null >> /root/pesan-9000.log 2>/dev/null || sleep 1; done" >/dev/null 2>&1 &
  sleep 1
  echo "== listener TCP 9000 $(hostname) aktif -> /root/pesan-9000.log"
  ss -ltn 2>/dev/null | grep -E 'State|:9000 ' || netstat -ltn | grep ':9000 '
}
```

![alt text](assets/17/dengar17-penpen.png)
![alt text](assets/17/dengar17-zeruel.png)

**Casper mengirim pesan ke IP Zeruel**:

```bash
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
```

![alt text](assets/17/test17-casper.png)

- `nc -v` mencetak `[192.222.4.82] 9000 (?) open`.
- `ss -tn` saat koneksi berlangsung menunjukkan `ESTAB ... 192.222.4.58:55124 192.222.4.82:9000`. Di mata Casper, lawan bicaranya adalah **Zeruel**.
- Ping ke Zeruel 3/3 berhasil, dan balasannya datang dari `192.222.4.82`.

**Counter dan tabel conntrack di Fuyutsuki:**

```bash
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
```

![alt text](assets/17/test17-fuyutsuki.png)

Entri conntrack TCP-nya:

```
tcp 6 431992 ESTABLISHED src=192.222.4.58 dst=192.222.4.82 sport=35070 dport=9000 src=192.222.3.195 dst=192.222.4.58 sport=9000 dport=35070 [ASSURED]
```

- **Arah asli** (bagian pertama): Casper `192.222.4.58` → **Zeruel `192.222.4.82`**:9000. Ini paket yang dikirim Casper.
- **Arah balasan** (bagian kedua): **Pen-Pen `192.222.3.195`**:9000 → Casper. Ini jejak pengalihannya: yang benar-benar menjawab adalah Pen-Pen. Saat diteruskan ke Casper, alamat itu diganti kembali menjadi Zeruel.
- **Counter DNAT = 4 paket**, sama dengan jumlah `test17` yang dijalankan Casper selama pengujian (empat koneksi TCP). Tabel nat hanya dilewati paket **pertama** tiap koneksi; paket berikutnya, termasuk balasan, diterjemahkan langsung oleh conntrack.

**Ping tidak dialihkan.** Selama pengujian Casper mengirim lebih dari 60 ping ke Zeruel (termasuk `ping -c 60` yang dijalankan di latar belakang), tapi counter DNAT tetap **4**, sama dengan jumlah koneksi TCP. Tidak ada satu pun ping yang cocok dengan rule `-p tcp`, dan balasan ping di Casper datang dari `192.222.4.82`. Entri conntrack ICMP tidak muncul di daftar `conntrack -L` pada container ini, jadi buktinya memakai counter rule tersebut.

**Pesan muncul di Pen-Pen, bukan di Zeruel:**

![alt text](assets/17/show17-penpen.png)
![alt text](assets/17/show17-zeruel-kosong.png)

**Pembanding: pesan dari Lilith ke Zeruel tidak dialihkan.** Lilith bukan Casper (tidak cocok dengan `-s 192.222.4.58`), dan paketnya masuk ke Fuyutsuki dari sisi Toji, bukan `eth0`. Pesannya sampai di Zeruel asli:

![alt text](assets/17/test17-lilith.png)
![alt text](assets/17/show17-zeruel-lilith.png)

| Pengujian | Hasil |
|---|---|
| Casper → `192.222.4.82:9000` | `exit=0`; Casper melihat lawan bicara `192.222.4.82:9000` |
| Log Pen-Pen port 9000 | `Halo Zeruel, ini pesan rahasia dari Magi-Casper (soal 17)` |
| Log Zeruel port 9000 | kosong (pesan Casper tidak pernah sampai) |
| Conntrack Fuyutsuki | arah asli ke Zeruel, arah balasan dari Pen-Pen |
| Casper → Zeruel (ping) | 3/3, dijawab `192.222.4.82`; counter DNAT tidak naik |
| Lilith → `192.222.4.82:9000` (pembanding) | sampai di Zeruel asli |

Rule DNAT tidak tersimpan otomatis. Kalau GNS3 mati, jalankan lagi `no17` di Fuyutsuki dan `dengar17` di Pen-Pen dan Zeruel.

---

### 18. Gerbang Monolith dan Radar — Shigeru

Monolith dan Radar adalah **zona sensitif** yang dijaga Shigeru:
- **Switch-Monolith** `192.222.4.80/29` (Zeruel `.82`, Armisael `.83`), langsung di `eth2` Shigeru.
- **Switch-Radar** `192.222.4.88/29` (Radar-Array `.90`), di belakang Makoto lewat `eth0`.

Aturannya:
- Node di dalam zona boleh memulai koneksi ke mana saja, dan balasannya tetap sampai.
- Node di luar zona tidak boleh memulai koneksi ke dalam zona, kecuali **ping dari subnet Terminal**.
- Penolakan harus berdasarkan **arah datang**, yaitu semua yang datang dari sisi Shigeru yang menghadap Gendou (`eth1`), tanpa menulis subnet luar satu per satu.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Pasang | Shigeru | `sh /root/shigeru_backup.sh no18` |
| 2. Terminal boleh ping | Magi-Casper | `sh /root/magi-casper_backup.sh test18` |
| 3. Luar zona ditolak | Lilith | `sh /root/lilith_backup.sh test18` |
| 4. Dari dalam boleh keluar | Zeruel | `sh /root/zeruel_backup.sh test18` |
| 5. Counter | Shigeru | `sh /root/shigeru_backup.sh test18` |

**Pemasangan** — tahap `no18` ([`shigeru_backup.sh`](scripts/router/shigeru_backup.sh)), dengan `TERMINAL18=192.222.4.56/29` dan `IF_UP=eth1`:

```bash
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
```

![alt text](assets/18/no18.png)

Penjelasan:

- **Chain FORWARD.** Shigeru adalah satu-satunya pintu antara zona (`eth2` ke Monolith, `eth0` ke Makoto/Radar) dan seluruh Geofront (`eth1` ke Gendou). Paket yang lewat Shigeru adalah paket yang diteruskan, jadi diperiksa di FORWARD.
- **Berdasarkan arah: `-i eth1`.** Semua yang masuk dari sisi Gendou dianggap luar zona, dari subnet mana pun. Tidak ada subnet luar yang ditulis, sehingga subnet baru di masa depan langsung ikut terblokir tanpa mengubah rule. Satu-satunya subnet yang ditulis adalah Terminal, karena itu pengecualian yang diminta soal.
- **Isi chain `GERBANG18`, dari atas:**
  1. `ESTABLISHED,RELATED → ACCEPT`: paket yang termasuk koneksi yang sudah ada, terutama **balasan** untuk koneksi yang dimulai dari dalam zona. Inilah yang membuat "balasannya tetap sampai".
  2. `echo-request` dari `192.222.4.56/29` → `ACCEPT`: pengecualian ping dari Terminal.
  3. Selain itu → `DROP`: koneksi baru dari luar ditolak.
- **Zona bebas keluar.** Paket dari dalam zona masuk ke Shigeru lewat `eth2` atau `eth0`, bukan `eth1`, jadi tidak pernah masuk ke `GERBANG18`. Lalu lintas Monolith ↔ Radar juga tidak lewat `eth1`.
- **Aman dijalankan ulang.** Chain dikosongkan lalu diisi lagi, dan lompatan lama dihapus sebelum dipasang yang baru.

**Casper (subnet Terminal) boleh ping ke zona:**

```bash
test18() {
  echo "== Uji soal 18 dari Casper (subnet Terminal): ping ke zona harus BERHASIL"
  echo "-- ping Zeruel (Switch-Monolith):"; ping -c 3 -W 2 192.222.4.82
  echo "-- ping Radar-Array (Switch-Radar):"; ping -c 3 -W 2 192.222.4.90
}
```

![alt text](assets/18/test18-casper.png)

Ping ke Zeruel dan Radar-Array sama-sama 3/3. TTL Radar-Array (60) satu lebih kecil dari Zeruel (61), karena ada satu router tambahan, yaitu Makoto.

**Lilith (luar zona) ditolak:**

```bash
test18() {
  echo "== Uji soal 18 dari Lilith (luar zona, bukan Terminal): semua harus GAGAL"
  echo "-- ping Zeruel (Switch-Monolith):"; ping -c 3 -W 2 192.222.4.82
  echo "-- ping Radar-Array (Switch-Radar):"; ping -c 3 -W 2 192.222.4.90
  echo "-- TCP ke Zeruel port 9000:"
  t0=$(date +%s); echo "Halo Zeruel dari Lilith (soal 18)" | nc -w 3 192.222.4.82 9000; rc=$?; t1=$(date +%s)
  echo "  -> nc Zeruel 192.222.4.82:9000  exit=$rc  durasi=$((t1-t0))s"
}
```

![alt text](assets/18/test18-lilith.png)

Ping ke Zeruel dan Radar-Array 100% loss. TCP ke Zeruel port 9000 gagal setelah **3 detik** (`exit=1`), karena paketnya di-`DROP` tanpa balasan sehingga `nc` menggantung sampai batas `-w 3`.

**Zeruel (dalam zona) boleh memulai koneksi ke mana saja:**

```bash
test18() {
  echo "== Uji soal 18 dari Zeruel (dalam zona): boleh memulai koneksi ke mana saja, balasan tetap sampai"
  echo "-- ping Lilith:"; ping -c 3 -W 2 192.222.4.74
  echo "-- ping Seele 8.8.8.8:"; ping -c 3 -W 2 8.8.8.8
  echo "-- TCP ke Tokyo3-Core port 80:"
  t0=$(date +%s); jawab=$(nc -w 3 192.222.4.106 80 </dev/null 2>/dev/null); rc=$?; t1=$(date +%s)
  echo "  -> nc Tokyo3-Core 192.222.4.106:80  exit=$rc  durasi=$((t1-t0))s  ${jawab:+jawaban: $jawab}"
}
```

![alt text](assets/18/test18-zeruel.png)

Ping ke Lilith dan ke Seele `8.8.8.8` berhasil, dan TCP ke Tokyo3-Core port 80 dijawab `Welcome to Tokyo3-Core`. Balasan semuanya masuk lewat `eth1`, dan lolos karena rule `ESTABLISHED,RELATED`.

**Counter di Shigeru:**

![alt text](assets/18/test18-shigeru.png)

| Rule | Paket | Asalnya |
|---|---|---|
| Lompatan `-i eth1 -j GERBANG18` | 25 | Jumlah ketiga rule di bawah (14 + 2 + 9) |
| `ESTABLISHED,RELATED → ACCEPT` | 14 | 4 ping Casper (ping ke-2 dan ke-3 dari tiap sesi) + 3 balasan Lilith + 3 balasan 8.8.8.8 + 4 paket balasan Tokyo3-Core |
| Ping dari Terminal → `ACCEPT` | 2 | **Satu per sesi ping** Casper (ke Zeruel dan ke Radar-Array) |
| `DROP` | 9 | 3 ping Lilith ke Zeruel + 3 ping ke Radar-Array + 3 SYN TCP (percobaan awal dan pengulangannya selama 3 detik) |

Counter pengecualian Terminal **2**, bukan 6, karena conntrack memperlakukan satu sesi `ping` (satu ID ICMP) sebagai satu "koneksi". Hanya echo-request **pertama** tiap sesi yang berstatus `NEW` dan dicocokkan oleh rule pengecualian. Setelah balasan pertama kembali, echo-request berikutnya sudah berstatus `ESTABLISHED` dan diterima oleh rule pertama.

| Pengujian | Hasil | Status |
|---|---|---|
| Casper (Terminal) → Zeruel, ping | 3/3 | Diizinkan (pengecualian) |
| Casper (Terminal) → Radar-Array, ping | 3/3 | Diizinkan (pengecualian) |
| Lilith → Zeruel, ping | 0/3 | Ditolak |
| Lilith → Radar-Array, ping | 0/3 | Ditolak |
| Lilith → Zeruel:9000, TCP | `exit=1`, 3 s | Ditolak |
| Zeruel → Lilith, ping | 3/3 | Dari dalam boleh keluar, balasan sampai |
| Zeruel → 8.8.8.8, ping | 3/3 | Dari dalam boleh keluar, balasan sampai |
| Zeruel → Tokyo3-Core:80, TCP | `Welcome to Tokyo3-Core` | Dari dalam boleh keluar, balasan sampai |

**Akibat ke soal sebelumnya.** Setelah `no18`, ping Lilith → Armisael (bukti soal 9) dan uji dari luar ke Monolith/Radar (soal 3) memang gagal. Ini akibat yang diminta soal 18, sehingga saat demo soal 3 dan 9 ditunjukkan sebelum `no18` dijalankan. Untuk melepasnya sementara: `iptables -D FORWARD -i eth1 -j GERBANG18`, lalu pasang lagi dengan `no18`. Firewall Shigeru tidak tersimpan otomatis; kalau GNS3 mati, jalankan lagi `no18`.

---

### 19. Hukuman untuk sang pengkhianat — Shigeru dan Zeruel

Armisael (`192.222.4.83`) tidak boleh lagi bicara dengan siapa pun, tapi Zeruel (`192.222.4.82`) di sebelahnya tidak boleh ikut terhukum. Semua lalu lintas masuk dan keluar Armisael harus diblokir, termasuk ke gateway dan ke tetangga satu switch. Isolasi **tidak boleh dikerjakan di dalam Armisael**, karena pengkhianat tidak bisa dipercaya. Untuk uji `nc`, listener TCP 9000 dinyalakan di Armisael, Zeruel, dan Lilith; uji ke Seele memakai TCP 53.

| Langkah | Node | Perintah |
|---|---|---|
| 1. Listener 9000 | Armisael, Zeruel, Lilith | `sh /root/<nama>_backup.sh dengar19` |
| 2. Kondisi awal | Armisael | `sh /root/armisael_backup.sh test19` |
| 3. Isolasi di gateway | Shigeru | `sh /root/shigeru_backup.sh no19` |
| 4. Isolasi di tetangga | Zeruel | `sh /root/zeruel_backup.sh no19` |
| 5. Armisael terkunci | Armisael | `sh /root/armisael_backup.sh test19` |
| 6. Zeruel tetap bebas | Zeruel | `sh /root/zeruel_backup.sh test19` |
| 7. Pesan yang masuk | Lilith, Armisael | `sh /root/<nama>_backup.sh show19` |
| 8. Counter | Shigeru, Zeruel | `sh /root/shigeru_backup.sh test19`, `sh /root/zeruel_backup.sh isolasi19` |

**Listener TCP 9000** — tahap `dengar19`, sama di ketiga node:

```bash
dengar19() { # listener TCP 9000, pesan masuk -> /root/pesan-9000.log
  pkill -f "PORT-9000;" 2>/dev/null; pkill -f "nc -l -p 9000" 2>/dev/null
  : > /root/pesan-9000.log
  nohup sh -c ": PORT-9000; while true; do nc -l -p 9000 </dev/null >> /root/pesan-9000.log 2>/dev/null || sleep 1; done" >/dev/null 2>&1 &
  sleep 1
  echo "== listener TCP 9000 $(hostname) aktif -> /root/pesan-9000.log"
  ss -ltn 2>/dev/null | grep -E 'State|:9000([[:space:]]|$)' || netstat -ltn | grep ':9000 '
}
```

![alt text](assets/19/dengar19-armisael.png)
![alt text](assets/19/dengar19-zeruel.png)
![alt text](assets/19/dengar19-lilith.png)

**Kondisi awal** — sebelum isolasi, Armisael masih bisa menghubungi semuanya. Satu-satunya kegagalan adalah `nc` ke gateway: Shigeru tidak punya layanan di port 9000, jadi kernel-nya langsung membalas RST (`exit=1`, 0 detik).

```bash
coba19() { # coba19 <ip> <port> <nama> : ping 2x lalu nc -w 3, cetak hasil ringkas
  if ping -c 2 -W 2 "$1" >/dev/null 2>&1; then p="BERHASIL"; else p="GAGAL   "; fi
  t0=$(date +%s)
  echo "Halo $3, ini pesan dari $(hostname) (soal 19)" | nc -w 3 "$1" "$2" >/dev/null 2>&1; rc=$?
  t1=$(date +%s)
  if [ $rc = 0 ]; then n="BERHASIL"; else n="GAGAL   "; fi
  printf "  %-22s ping: %s   nc %-5s: %s (exit=%s, %ss)\n" "$3 ($1)" "$p" "$2" "$n" "$rc" "$((t1-t0))"
}

test19() {
  echo "== Uji soal 19 dari $(hostname): SEMUA harus GAGAL"
  coba19 8.8.8.8 53 "Seele"
  coba19 192.222.4.82 9000 "Zeruel"
  coba19 192.222.4.74 9000 "Lilith"
  coba19 192.222.4.81 9000 "gateway Shigeru"
}
```

![alt text](assets/19/sebelum-armisael.png)

**Isolasi** — tahap `no19`. Isinya sama di Shigeru dan Zeruel; yang berbeda hanya chain bawaan yang melompat ke `ISOLASI19` (Shigeru: `INPUT FORWARD OUTPUT`, Zeruel: `INPUT OUTPUT`). Potongan dari [`shigeru_backup.sh`](scripts/router/shigeru_backup.sh), dengan `PENGKHIANAT19=192.222.4.83`:

```bash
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
```

![alt text](assets/19/no19-shigeru.png)
![alt text](assets/19/no19-zeruel.png)

Penjelasan:

- **Kenapa dua tempat.** Isolasi tidak boleh dipasang di Armisael, jadi harus dikerjakan oleh node yang dilewati paket Armisael:
  - **Shigeru (gateway)** melihat semua paket Armisael yang keluar dari Switch-Monolith, paket yang ditujukan ke Shigeru sendiri, dan paket dari luar menuju Armisael. Karena itu chain `ISOLASI19` dipasang di **FORWARD** (paket yang lewat), **INPUT** (paket ke gateway), dan **OUTPUT** (paket dari gateway ke Armisael).
  - **Zeruel (tetangga satu switch).** Paket Armisael ↔ Zeruel lewat switch langsung dan **tidak pernah melewati router**, sehingga Shigeru tidak bisa memblokirnya. Satu-satunya node selain Armisael yang melihat paket itu adalah Zeruel sendiri, jadi Zeruel memblokirnya di **INPUT** (dari Armisael) dan **OUTPUT** (ke Armisael). Switch-Monolith hanya berisi Zeruel dan Armisael, jadi tidak ada tetangga lain yang perlu dipasangi rule.
- **Kedua arah.** `-s 192.222.4.83` menangkap semua yang dikirim Armisael, dan `-d 192.222.4.83` menangkap semua yang ditujukan ke Armisael. Satu chain dipakai di beberapa chain bawaan sekaligus: di INPUT yang bekerja rule `-s`, di OUTPUT rule `-d`, dan di FORWARD keduanya.
- **Zeruel tidak ikut terhukum**, karena rule hanya mencocokkan alamat Armisael.
- **Urutan 1.** Lompatan ke `ISOLASI19` disisipkan paling atas, sebelum `GERBANG18` (soal 18). Di output `iptables -S` Shigeru terlihat `-A FORWARD -j ISOLASI19` berada di atas `-A FORWARD -i eth1 -j GERBANG18`.
- **DROP**: Armisael tidak mendapat balasan apa pun, termasuk pesan penolakan.

**Armisael terkunci** — semua ping dan `nc` gagal. Bandingkan `nc` ke gateway: sebelum isolasi gagal dalam 0 detik (RST karena tidak ada layanan), sekarang gagal setelah 3 detik karena paketnya dibuang sebelum sampai ke Shigeru.

![alt text](assets/19/test19-armisael.png)

**Zeruel tetap bebas** — Seele (TCP 53) dan Lilith (TCP 9000) berhasil, sedangkan Armisael gagal karena rule `OUTPUT` Zeruel membuang paketnya:

```bash
test19() {
  echo "== Uji soal 19 dari $(hostname): Seele dan Lilith BERHASIL, Armisael GAGAL"
  coba19 8.8.8.8 53 "Seele"
  coba19 192.222.4.74 9000 "Lilith"
  coba19 192.222.4.83 9000 "Armisael"
}
```

![alt text](assets/19/test19-zeruel.png)

**Pesan yang masuk:**

![alt text](assets/19/show19-lilith.png)
![alt text](assets/19/show19-armisael.png)

- **Lilith:** pesan dari Armisael berasal dari uji kondisi awal (langkah 2, sebelum isolasi). Setelah isolasi, yang masuk hanya pesan dari Zeruel.
- **Armisael:** kosong. Pesan Zeruel ke Armisael tidak pernah keluar dari Zeruel.

**Counter:**

![alt text](assets/19/test19-shigeru.png)
![alt text](assets/19/isolasi19-zeruel.png)

| Node | Rule | Paket | Asalnya |
|---|---|---|---|
| Shigeru | `-s 192.222.4.83 DROP` | 15 | lewat INPUT 5 (2 ping + 3 SYN ke gateway) + lewat FORWARD 10 (ke Seele dan Lilith: masing-masing 2 ping + 3 SYN) |
| Shigeru | `-d 192.222.4.83 DROP` | 0 | tidak ada yang mencoba mengirim ke Armisael lewat Shigeru |
| Zeruel | `-s 192.222.4.83 DROP` | 5 | Armisael ke Zeruel: 2 ping + 3 SYN (lewat INPUT Zeruel) |
| Zeruel | `-d 192.222.4.83 DROP` | 5 | Zeruel ke Armisael: 2 ping + 3 SYN (lewat OUTPUT Zeruel) |

Tiga SYN per percobaan `nc` adalah percobaan awal ditambah pengulangannya selama batas `-w 3`. Counter Zeruel juga membuktikan pembagian tugasnya: paket Armisael ↔ Zeruel tidak pernah terlihat di Shigeru, karena hanya lewat switch.

| Pengujian | Sebelum isolasi | Setelah isolasi |
|---|---|---|
| Armisael → Seele (ping, TCP 53) | berhasil | **gagal** |
| Armisael → Zeruel (ping, TCP 9000) | berhasil | **gagal** |
| Armisael → Lilith (ping, TCP 9000) | berhasil | **gagal** |
| Armisael → gateway Shigeru (ping) | berhasil | **gagal** |
| Zeruel → Seele (ping, TCP 53) | – | **berhasil** |
| Zeruel → Lilith (ping, TCP 9000) | – | **berhasil** |
| Zeruel → Armisael (ping, TCP 9000) | – | gagal (masuk ke Armisael juga diblokir) |

Setelah soal 19, semua uji yang melibatkan Armisael (soal 3 dan 9) memang gagal. Untuk melepas isolasi sementara: di Shigeru `for c in INPUT FORWARD OUTPUT; do iptables -D $c -j ISOLASI19; done`, dan di Zeruel `for c in INPUT OUTPUT; do iptables -D $c -j ISOLASI19; done`. Firewall tidak tersimpan otomatis; kalau GNS3 mati, jalankan lagi `no19` di Shigeru dan Zeruel.

---

**Babak Final — Siap Dihancurkan, Siap Dibangun Lagi**

### 20. Uji kebakaran Geofront — Gendou, Shigeru, Magi-Casper

NERV harus bisa dibangun ulang dengan cepat. Di tiga node pilihan (minimal satu router):
1. Rule disimpan dengan `iptables-save` ke `/root/<nama>.rules`.
2. Semua rule iptables (termasuk tabel nat) dan rute yang kami tambahkan sendiri dihapus.
3. Rule dipulihkan dengan `iptables-restore` dan rute dengan `/root/<nama>.sh`, **dua kali berturut-turut**.

Hasilnya harus sama: rule dan rute tidak dobel, jumlah baris `iptables -S` dan `iptables -t nat -S` sama setelah pemulihan pertama dan kedua, dan node berfungsi seperti semula.

**Node yang dipilih:**

| Node | Jenis | Kenapa dipilih |
|---|---|---|
| **Magi-Casper** | host | Firewall policy INPUT DROP (soal 11–12) dan default route. Mewakili node yang bukan router. |
| **Shigeru** | router | Punya chain buatan sendiri (`GERBANG18`, `ISOLASI19`), rule conntrack, default route, dan rute `192.222.4.88/29` via Makoto. |
| **Gendou** | router | Paling lengkap: tabel nat (MASQUERADE soal 4), firewall policy DROP (soal 5), dan 23 rute statis. Kalau Gendou bisa dibangun ulang, seluruh Geofront ikut pulih. |

`<nama>` diambil dari hostname dalam huruf kecil: `magi-casper`, `shigeru`, `gendou`. Di Shigeru dan Gendou sudah ada file `/root/<nama>.sh` lama, sehingga isinya dicadangkan dulu ke `/root/<nama>.sh.bak-lama` dan tidak hilang.

**Tahap di setiap node** ([`gendo_backup.sh`](scripts/router/gendo_backup.sh), [`shigeru_backup.sh`](scripts/router/shigeru_backup.sh), [`magi-casper_backup.sh`](scripts/host/magi-casper_backup.sh); isi blok soal 20 sama di ketiganya):

| Tahap | Isi |
|---|---|
| `simpan20` | `iptables-save > /root/<nama>.rules`; membuat `/root/<nama>.sh` berisi `ip route replace` untuk setiap rute buatan sendiri; mencatat jumlah baris **asli** |
| `hapus20` | Flush dan hapus chain di tabel filter, nat, mangle, raw; policy dikembalikan ke ACCEPT; rute di `/root/<nama>.sh` dihapus |
| `pulih20` | `iptables-restore < /root/<nama>.rules` lalu `sh /root/<nama>.sh` (dijalankan dua kali) |
| `cek20` | Tabel jumlah baris asli, dihapus, pulih-1, pulih-2, dan cek rute dobel |
| `test20` | Uji fungsi node setelah pemulihan |

```bash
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
```

Penjelasan:

- **Rule tidak dobel.** `iptables-restore` tanpa `--noflush` **mengganti seluruh isi tabel** yang tercantum di file (filter dan nat) dengan isi file, bukan menambahkan. Dijalankan berapa kali pun, hasilnya selalu sama dengan file. Policy asli (misalnya `INPUT DROP` di Casper atau `FORWARD DROP` di Gendou) ikut kembali, karena tersimpan di file `.rules`.
- **Rute tidak dobel.** `/root/<nama>.sh` memakai `ip route replace`: rute dibuat kalau belum ada, dan ditimpa kalau sudah ada. Dengan `ip route add`, pemulihan kedua akan gagal dengan `File exists`.
- **"Rute yang kami tambahkan sendiri"** adalah semua rute `via`: rute statis dan default route ke router induk, yang semuanya berasal dari Edit network configuration. Yang **tidak** termasuk:
  - rute *connected* (`proto kernel`), dibuat kernel otomatis dari IP interface;
  - default route Gendou ke NAT1 (`default via 192.168.122.1 dev eth10`), yang diberikan DHCP. Interface NAT1 dibaca dari `/root/.nat_if`.
- **Hapus "semua" rule.** Semua tabel dikosongkan (`-F`) dan chain buatannya dihapus (`-X`). Policy dikembalikan ke ACCEPT, karena node dengan policy DROP tanpa rule sama sekali tidak bisa dipakai, padahal yang diminta adalah menghapus rule.
- **Pengaman.** `simpan20` menolak menyimpan kalau rule sedang kosong, supaya cadangan `.rules` tidak tertimpa keadaan kosong. `pulih20` memasang ulang `iptables` kalau paketnya hilang (misalnya setelah GNS3 mati).

**Urutan pengerjaan:** satu node sampai selesai, baru pindah ke node berikutnya, dengan urutan Magi-Casper, Shigeru, Gendou. Gendou dikerjakan terakhir karena `hapus20` di Gendou memutus internet dan rute seluruh Geofront. Di setiap node, efeknya juga diuji dari node lain **saat terhapus** dan **setelah dipulihkan**.

#### Magi-Casper (host)

**Simpan dan hapus:**

![alt text](assets/20/casper-simpan-hapus.png)

`/root/magi-casper.sh` berisi satu rute: `ip route replace default via 192.222.4.57 dev eth0`. Setelah `hapus20`, `iptables -S` tinggal 3 baris policy, `iptables -t nat -S` tinggal 4 baris policy, dan `ip route` hanya menyisakan rute *connected* `192.222.4.56/29`.

**Saat terhapus**, Balthasar **bisa** mem-ping Casper, karena rule soal 11 ikut hilang:

![alt text](assets/20/casper-balthasar-saat-hapus.png)

**Pulih dua kali, cek, dan test:**

![alt text](assets/20/casper-pulih-cek-test.png)

**Setelah dipulihkan**, ping Balthasar ke Casper kembali **ditolak**, sedangkan TCP 5000 tetap `exit=0`:

![alt text](assets/20/casper-balthasar-setelah-pulih.png)

#### Shigeru (router)

**Simpan dan hapus:**

![alt text](assets/20/shigeru-simpan-hapus.png)

`/root/shigeru.sh` berisi dua rute: default via Gendou (`192.222.4.129 dev eth1`) dan `192.222.4.88/29 via 192.222.4.170 dev eth0` (Radar lewat Makoto). Setelah `hapus20`, rule `GERBANG18` dan `ISOLASI19` hilang dan rute tinggal tiga rute *connected*.

**Saat terhapus**, Casper maupun Lilith sama-sama **tidak bisa** mencapai zona. Shigeru kehilangan default route, sehingga balasan Zeruel dan Radar-Array tidak tahu jalan kembali ke Casper dan Lilith:

![alt text](assets/20/shigeru-test18-saat-hapus.png)

**Pulih dua kali, cek, dan test.** Rule `ISOLASI19` dan `GERBANG18` kembali dengan urutan yang sama, dan ping ke Gendou, Seele, Radar-Array, serta Zeruel OK:

![alt text](assets/20/shigeru-pulih-cek-test.png)

**Setelah dipulihkan**, aturan soal 18 berjalan lagi persis seperti semula: Casper (Terminal) berhasil ping ke zona, Lilith tetap ditolak:

![alt text](assets/20/shigeru-test18-setelah-pulih.png)

#### Gendou (router pusat)

**Simpan.** `/root/gendou.sh` berisi **23 rute**, sama dengan rute statis Gendou dari soal 3. Default route DHCP ke NAT1 tidak ikut:

![alt text](assets/20/gendou-simpan.png)

**Hapus.** Ke-23 rute dihapus. Yang tersisa hanya default route DHCP (`default via 192.168.122.1 dev eth10 metric 5256`) dan rute *connected* setiap interface (10 baris):

![alt text](assets/20/gendou-hapus.png)

**Saat terhapus**, Unit-01 tidak bisa ke internet maupun ke Lilith, karena Gendou tidak punya MASQUERADE dan tidak tahu rute ke cabang-cabangnya:

![alt text](assets/20/gendou-unit01-saat-hapus.png)

**Pulih dua kali dan cek:**

![alt text](assets/20/gendou-pulih-cek.png)

**Cek dan test:**

![alt text](assets/20/gendou-cek-test.png)

MASQUERADE kembali (`-s 192.222.0.0/16 -o eth10`), FORWARD kembali ke policy DROP dengan 3 rule, dan ping ke Seele, Lilith, Unit-01, serta Pen-Pen OK.

Satu baris `[GAGAL]` ke **Radar-Array** adalah perilaku yang **benar**. Ping dari Gendou ke Radar-Array masuk ke Shigeru lewat `eth1` (sisi Gendou), dan Gendou bukan subnet Terminal. Rule `GERBANG18` soal 18 di Shigeru membuangnya, sama seperti ping Lilith. Baris ini justru membuktikan dua hal:
- rute ringkasan Gendou ke `192.222.4.80/28` sudah kembali (paketnya sampai ke Shigeru, lalu ditolak di sana);
- firewall soal 18 di Shigeru tetap utuh setelah pemulihan.

**Setelah dipulihkan**, Unit-01 kembali bisa ke internet dan ke Lilith:

![alt text](assets/20/gendou-unit01-setelah-pulih.png)

#### Ringkasan

| Node | Tahap | `iptables -S` | `iptables -t nat -S` | `ip route` |
|---|---|---:|---:|---:|
| Magi-Casper | asli | 7 | 4 | 2 |
| | dihapus | 3 | 4 | 1 |
| | pulih-1 | **7** | **4** | **2** |
| | pulih-2 | **7** | **4** | **2** |
| Shigeru | asli | 14 | 4 | 5 |
| | dihapus | 3 | 4 | 3 |
| | pulih-1 | **14** | **4** | **5** |
| | pulih-2 | **14** | **4** | **5** |
| Gendou | asli | 10 | 5 | 33 |
| | dihapus | 3 | 4 | 10 |
| | pulih-1 | **10** | **5** | **33** |
| | pulih-2 | **10** | **5** | **33** |

Di ketiga node, **pulih-1 = pulih-2 = asli**, dan `cek20` mencetak `[OK] tidak ada rute dobel`. Pemulihan kedua tidak menambah satu baris pun. Uji dari node lain juga menunjukkan setiap node berfungsi seperti semula:

| Node | Saat terhapus | Setelah dipulihkan |
|---|---|---|
| Magi-Casper | Balthasar **bisa** ping Casper (firewall hilang) | ping Balthasar ke Casper ditolak lagi, TCP 5000 tetap hidup |
| Shigeru | Casper dan Lilith tidak bisa ke zona (default route hilang) | Casper berhasil, Lilith ditolak (soal 18 utuh) |
| Gendou | Unit-01 tidak bisa ke internet maupun ke Lilith | Unit-01 ke 8.8.8.8 dan Lilith berhasil |

File `.rules` dan `.sh` tersimpan di `/root`, sehingga tetap ada walaupun GNS3 mati. Rule ketiga node ini bisa dibangun ulang hanya dengan `pulih20`, tanpa menjalankan ulang `no4`, `no5`, `no12`, `no18`, dan `no19` satu per satu.

