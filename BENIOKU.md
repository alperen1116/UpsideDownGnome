# GNOME 3.0 → Debian portu: kaynak ve derleme kiti

Bu kitte hazır .deb'in kaynak kodu (GPL gereği) ve yamaları var. Debian 11 veya 12
için paketi kendi makinende derlemek de bu kitle yapılıyor.

## Hazır .deb hangi sistemlerde çalışır?
`gnome-3.0-desktop_3.0.2-2~g3deb13_amd64.deb`, glibc 2.39 ile derlendi. Bu yüzden
**Debian 13 (trixie) ve sonrasında** çalışır. Debian 11/12'de glibc daha eski olduğu için
kurulmaz. Onlar için aşağıdaki adımlarla kendi .deb'ini derlemen gerekiyor.

## Debian 11 / 12 için derleme (sanal makinede veya chroot'ta, root olarak)
    sudo apt install git
    sudo ./build-all.sh     # ~1-2 saat; GitHub'dan GNOME 3.0 kaynaklarını çeker
    sudo ./package.sh       # out/ klasörüne .deb üretir
    sudo apt install ./out/gnome-3.0-desktop_*.deb

Not: Kit Debian 13 sınıfı bir sistemde (Ubuntu 24.04) test edildi. Debian 11/12'de
denenmedi; bir adımda hata alırsan hata veren kısmın son 20-30 satırını gönder.

## İçerik
- `patches/` – her GNOME bileşeni için port yaması ve temel alınan git sürümleri
- `tarballs/` – SpiderMonkey 1.8.5, GConf 3.2.6, libcroco 0.6.8 kaynakları, tema
- `packaging/` – oturum başlatıcı, GSettings birleştirici, DEBIAN dosyaları
- `b.sh`, `env.sh` – derleme yardımcıları

build-all.sh, GNOME Terminal 3.0.0 ve GNOME 3.0 simge temasını da derler. Bunlar package.sh ile tek bir .deb içine konur.
