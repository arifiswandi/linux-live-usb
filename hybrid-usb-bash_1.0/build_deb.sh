#!/bin/bash
# Simpan sebagai build_deb.sh

# 1. Nama folder proyek
PROJECT="hybrid-usb-bash_1.0"

# 2. Pastikan file skrip bash Anda sudah ada di lokasi yang benar
# Ganti 'script_anda.sh' dengan nama file bash zenity yang tadi kita buat
cp hybrid-maker-gui.sh $PROJECT/usr/bin/hybrid-usb-tool
chmod +x $PROJECT/usr/bin/hybrid-usb-tool

# 3. Bangun paket
dpkg-deb --build $PROJECT

echo "Selesai! File ${PROJECT}.deb telah berhasil dibuat."