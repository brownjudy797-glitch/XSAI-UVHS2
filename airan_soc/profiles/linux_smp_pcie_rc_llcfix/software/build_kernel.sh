#!/bin/bash
set -euo pipefail
profile=$(cd "$(dirname "$0")/.." && pwd)
if [ "$#" -gt 0 ]; then
    profile=$(realpath "$1")
fi
soc=$(cd "$profile/../.." && pwd)
old=$soc/software/usbip_b210
base=$soc/profiles/linux_vendor_ddr/software/linux_boot
kernel=/home/suat/nexst/work_farm/software/linux
build=$profile/build/linux
mkdir -p "$build"
awk '$2 !~ "^/opt/usbip(/|$)" && $2 != "/init"' "$old/initramfs.list" > "$build/initramfs.list"
printf 'file /init %s 0755 0 0\n' "$profile/software/init-direct-rc.sh" >> "$build/initramfs.list"
printf 'dir /opt/uhd 0755 0 0\n' >> "$build/initramfs.list"
printf 'file /usr/bin/check-b210 %s 0755 0 0\n' "$profile/software/check-b210.sh" >> "$build/initramfs.list"
while IFS= read -r entry; do
    relative=$(realpath --relative-to="$old/guest-uhd" "$entry")
    target=/opt/uhd/$relative
    if [ -L "$entry" ]; then
        printf 'slink %s %s 0777 0 0\n' "$target" "$(readlink "$entry")"
    elif [ -d "$entry" ]; then
        printf 'dir %s 0755 0 0\n' "$target"
    else
        printf 'file %s %s 0755 0 0\n' "$target" "$entry"
    fi
done < <(find "$old/guest-uhd" -mindepth 1 | sort) >> "$build/initramfs.list"
test -x "$soc/software/gbus_terminal/gbus_shell"
printf 'file /usr/bin/gbus_shell %s 0755 0 0\n' "$soc/software/gbus_terminal/gbus_shell" >> "$build/initramfs.list"
# Use the glibc matching the existing /lib interpreter, including for PTY children.
printf 'slink /lib/libc.so.6 /opt/oai/lib/libc.so.6 0777 0 0\n' >> "$build/initramfs.list"
# usbutils and USB-only device names. BusyBox lsusb remains available via busybox.
bash "$old/lsusb_rc/manifest.sh" >> "$build/initramfs.list"
config=$old/guest-build/.config
jobs=8
if [ "$#" -gt 1 ]; then
    config=$2
    jobs=10
fi
cp "$config" "$build/.config"
"$kernel/scripts/config" --file "$build/.config" --enable PCI --enable PCI_MSI --enable PCIEPORTBUS --enable PCIE_XILINX_DMA_PL --enable USB_PCI --enable USB_XHCI_HCD --enable USB_XHCI_PCI --enable DMA_RESTRICTED_POOL --enable SWIOTLB --disable USBIP_CORE --disable USBIP_VHCI_HCD --set-str INITRAMFS_SOURCE "$build/initramfs.list"
export LD_LIBRARY_PATH="$base/toolchain/usr/lib/x86_64-linux-gnu:/home/suat/.local/opt/riscv-gcc9/lib"
args=(-C "$kernel" "O=$build" ARCH=riscv CROSS_COMPILE=/home/suat/.local/opt/riscv-gcc9/usr/bin/riscv64-unknown-elf- "CC=$base/toolchain/bin/riscv64-airan-gcc" "LD=$base/toolchain/usr/bin/riscv64-linux-gnu-ld")
make "${args[@]}" olddefconfig
for option in PCI PCI_MSI PCIE_XILINX_DMA_PL USB_XHCI_HCD USB_XHCI_PCI DMA_RESTRICTED_POOL; do
    grep -Fx "CONFIG_$option=y" "$build/.config"
done
make "${args[@]}" -j"$jobs" Image
sha256sum "$build/arch/riscv/boot/Image"
