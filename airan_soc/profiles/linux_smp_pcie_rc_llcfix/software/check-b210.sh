#!/bin/sh
set -eu
[ "$(uname -m)" = riscv64 ] || { echo "Expected XiangShan RISC-V Linux"; exit 2; }
grep -Fq 'ICT,xiangshan' /proc/cpuinfo || { echo "Expected XiangShan CPU"; exit 2; }
rc=$(readlink -f /sys/bus/platform/devices/60000000.pcie)
test -d "$rc" && test -L "$rc/driver"
echo "PCIE_ROOT $rc driver=$(basename "$(readlink "$rc/driver")")"

usb_snapshot() {
    for dev in /sys/bus/usb/devices/*; do
        [ -r "$dev/idVendor" ] || continue
        id=$(cat "$dev/idVendor"):$(cat "$dev/idProduct")
        case "$id" in 2500:0020|3923:7814) ;; *) continue ;; esac
        path=$(readlink -f "$dev")
        case "$path" in "$rc"/pci*/*/usb*/*) ;; *) continue ;; esac
        upstream=$(dirname "$(dirname "$path")")
        [ "$(basename "$(readlink "$upstream/driver")")" = xhci_hcd ] || continue
        speed=$(cat "$dev/speed")
        printf 'B210_DIRECT id=%s speed=%s serial=%s product=%s path=%s\n' \
            "$id" "$speed" "$(cat "$dev/serial")" "$(cat "$dev/product")" "$path"
        return 0
    done
    return 1
}

uhd() {
    program=$1
    shift
    UHD_IMAGES_DIR=/opt/uhd/images /opt/uhd/lib/ld-linux-riscv64-lp64d.so.1 \
        --library-path /opt/uhd/lib "/opt/uhd/bin/$program" "$@"
}

echo PRE_FIRMWARE
usb_snapshot
uhd uhd_find_devices --args type=b200,serial=31EC606
echo POST_FIRMWARE
usb_snapshot
if [ "$speed" -lt 5000 ]; then
    echo "B210_USB3_PENDING speed=$speed"
fi
probe=/tmp/direct-b210-uhd.log
if uhd uhd_usrp_probe --args type=b200,serial=31EC606,master_clock_rate=16000000 > "$probe" 2>&1; then
    cat "$probe"
else
    cat "$probe"
    exit 3
fi
echo POST_UHD
usb_snapshot
grep -Eq 'Operating over USB 3' "$probe"
[ "$speed" -ge 5000 ]
echo XIANGSHAN_DIRECT_B210_UHD_USB3_PASS
