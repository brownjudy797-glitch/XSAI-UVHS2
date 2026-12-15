#!/bin/bash
# Output extra initramfs entries for the F0 dual-core RC Linux image.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
bin=$p/unpack/usr/bin/lsusb
db=$p/sysroot/etc/udev/hwdb.bin
test -s "$bin" && test -s "$db" && test -s "$p/lsusb-wrapper" || { echo "Run bash $p/prepare.sh first" >&2; exit 1; }
cat <<EOF
dir /opt/usbutils 0755 0 0
file /opt/usbutils/lsusb $bin 0755 0 0
file /opt/usbutils/run $p/lsusb-wrapper 0755 0 0
file /opt/usbutils/copyright $p/unpack/usr/share/doc/usbutils/copyright 0644 0 0
dir /etc/udev 0755 0 0
file /etc/udev/hwdb.bin $db 0644 0 0
slink /bin/lsusb /opt/usbutils/run 0777 0 0
EOF
