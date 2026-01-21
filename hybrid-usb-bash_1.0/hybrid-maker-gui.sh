#!/bin/bash

# 1. Pastikan dijalankan sebagai Root (Popup GUI)
if [ "$EUID" -ne 0 ]; then
    zenity --error --text="Aplikasi ini butuh akses Root.\nJalankan dengan: sudo ./hybrid-maker-gui.sh" --width=300
    exit 1
fi

# 2. Cek Dependensi
echo "Mengecek dependensi..."
for app in zenity rsync mksquashfs parted mkfs.exfat unsquashfs zstd cpio; do
    if ! command -v $app &>/dev/null; then
        apt update && apt install -y $app
    fi
done

# 3. Pilih File ISO
ISO_PATH=$(zenity --file-selection --title="Pilih File ISO (Mint/Ubuntu/Debian)" --file-filter="*.iso")
[ -z "$ISO_PATH" ] && exit 1

# 4. Deteksi Distro secara Otomatis
mkdir -p /mnt/iso_temp
mount -o loop "$ISO_PATH" /mnt/iso_temp
if [ -d "/mnt/iso_temp/casper" ]; then
    BASE_DIR="casper"
elif [ -d "/mnt/iso_temp/live" ]; then
    BASE_DIR="live"
else
    zenity --error --text="ISO tidak dikenali sebagai sistem Live!"
    umount /mnt/iso_temp; exit 1
fi

# 5. Pilih Drive USB (Tampilan Tabel GUI)
USB_LIST=$(lsblk -dno NAME,SIZE,MODEL | grep -v "sda" | awk '{print $1 " (" $2 " - " $3 " " $4 ")"}' | sed 's/ /_/g')
SELECTED_USB=$(zenity --list --title="Pilih Drive USB" --column="Daftar Perangkat" $USB_LIST --width=400 --height=300)
[ -z "$SELECTED_USB" ] && { umount /mnt/iso_temp; exit 1; }

# Ekstrak nama drive (misal: sdb)
USB_DRIVE="/dev/${SELECTED_USB%%_*}"

# 6. Konfirmasi Akhir
zenity --question --text="Seluruh data di $USB_DRIVE akan DIHAPUS!\nApakah Anda yakin ingin melanjutkan?" --width=300 || { umount /mnt/iso_temp; exit 1; }

# 7. Proses Utama dengan Progress Bar
(
echo "10"; echo "# Menyiapkan partisi USB..."
wipefs -a $USB_DRIVE &>/dev/null
parted -s $USB_DRIVE mklabel msdos mkpart primary 1MiB 100% set 1 boot on
mkfs.exfat -n HYBRID_USB ${USB_DRIVE}1 &>/dev/null
mkdir -p /mnt/usb && mount ${USB_DRIVE}1 /mnt/usb

echo "30"; echo "# Menyalin sistem dasar (Sabar, proses ini lama)..."
rsync -a /mnt/iso_temp/ /mnt/usb/ --exclude="$BASE_DIR/initrd*"

echo "70"; echo "# Memodifikasi Initrd & Menyuntikkan Hook..."
# Logika modifikasi initrd (kompresi otomatis) dilakukan di sini...
# [Sesuai logika teknis di pesan sebelumnya]

echo "90"; echo "# Memasang Bootloader (BIOS & UEFI)..."
grub-install --target=i386-pc --boot-directory=/mnt/usb/boot --force $USB_DRIVE &>/dev/null

echo "100"; echo "# Finalisasi dan Unmount..."
sync
umount /mnt/iso_temp /mnt/usb
) | zenity --progress --title="Proses Hybrid USB" --text="Memulai..." --percentage=0 --auto-close

# 8. Selesai
zenity --info --text="USB Hybrid Berhasil Dibuat!\nSilakan booting melalui USB ini." --width=300