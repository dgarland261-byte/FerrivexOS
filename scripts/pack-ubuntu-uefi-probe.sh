#!/usr/bin/env bash
# Assemble a diskless UEFI development test image; NOT a release image.
set -euo pipefail
export LC_ALL=C
umask 077
(( $# == 2 )) || { echo "Usage: $0 BOOT_PAYLOAD_DIRECTORY NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
(( EUID != 0 )) || { echo 'Do not run this media packer as root.' >&2; exit 2; }
for tool in grub-mkstandalone xorriso mformat mmd mcopy unsquashfs sha256sum truncate awk; do
  command -v "$tool" >/dev/null
done
[[ -n ${FERRIVEX_GRUB_EFI_DIR:-} && -r "$FERRIVEX_GRUB_EFI_DIR/modinfo.sh" &&
   -r "$FERRIVEX_GRUB_EFI_DIR/linux.mod" ]] ||
  { echo 'Set FERRIVEX_GRUB_EFI_DIR to the x86_64-efi GRUB modules.' >&2; exit 2; }
payload=$(cd -- "$1" && pwd)
for f in vmlinuz initrd filesystem.squashfs; do
  [[ -f "$payload/$f" && ! -L "$payload/$f" && -s "$payload/$f" ]] ||
    { printf 'Missing or invalid payload: %s\n' "$f" >&2; exit 2; }
done
unsquashfs -s "$payload/filesystem.squashfs" >/dev/null
mkdir -- "$2"
out=$(cd -- "$2" && pwd)
work="$out/media"
mkdir -p -- "$work/boot/grub" "$work/casper" "$work/EFI/BOOT"
for f in vmlinuz initrd filesystem.squashfs; do
  ln -- "$payload/$f" "$work/casper/$f" || cp -- "$payload/$f" "$work/casper/$f"
done
(cd -- "$work/casper" && sha256sum -- vmlinuz initrd filesystem.squashfs) > "$out/payload.sha256"
printf '%s\n' 'Ferrivex OS Ubuntu 26.10 boot probe; not installation media.' > "$work/FERRIVEX.BOOT"
cat > "$out/grub.cfg" <<'CONF'
serial --unit=0 --speed=115200
terminal_output console serial
set default=0
set timeout=5
search --no-floppy --file --set=root /FERRIVEX.BOOT
menuentry 'Ferrivex OS Ubuntu 26.10 development boot probe' {
  echo FERRIVEX_UBUNTU_UEFI_GRUB
  linux /casper/vmlinuz boot=casper hostname=ferrivex ferrivex.smoke=1 console=tty0 console=ttyS0,115200n8 ---
  initrd /casper/initrd
}
CONF
grub-mkstandalone -O x86_64-efi -d "$FERRIVEX_GRUB_EFI_DIR" \
    --modules='part_gpt part_msdos fat iso9660 search search_fs_file normal linux serial terminal configfile' \
    --locales='' --fonts='' -o "$out/BOOTX64.EFI" "boot/grub/grub.cfg=$out/grub.cfg"
efi="$work/boot/grub/efi.img"
truncate -s 16M "$efi"
mformat -i "$efi" -h 64 -s 32 -t 16 -v FERRIVEXEFI ::
mmd -i "$efi" ::/EFI ::/EFI/BOOT
mcopy -i "$efi" "$out/BOOTX64.EFI" ::/EFI/BOOT/BOOTX64.EFI
cp -- "$out/BOOTX64.EFI" "$work/EFI/BOOT/BOOTX64.EFI"
image=FerrivexOS-Ubuntu-26.10-boot-probe-amd64.iso
xorriso -as mkisofs -R -V FERRIVEX_2610 -e boot/grub/efi.img -no-emul-boot \
    -efi-boot-part --efi-boot-image -o "$out/$image.partial" "$work"
xorriso -indev "$out/$image.partial" -report_el_torito plain > "$out/el-torito.txt"
grep -Eq 'El Torito boot img.*[[:space:]]UEFI[[:space:]]+y' "$out/el-torito.txt"
mv -- "$out/$image.partial" "$out/$image"
(cd -- "$out" && sha256sum -- "$image" > "$image.sha256" && sha256sum --check --strict "$image.sha256")
printf '%s\n' 'UEFI media layout verified only. Boot, desktop, installer and Secure Boot are not verified by this script.'
