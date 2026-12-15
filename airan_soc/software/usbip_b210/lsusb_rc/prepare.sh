#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
r=../../oai_rfsim
python3 - <<'PY'
import lzma,hashlib,pathlib,subprocess
for b in lzma.open('../../oai_rfsim/cache/debian-trixie-riscv64-Packages.xz','rt').read().split('\n\n'):
 if not b.startswith('Package: usbutils\n'):continue
 d=dict(line.split(': ',1) for line in b.splitlines() if ': ' in line and not line.startswith(' '))
 print(d['Filename'],d['Depends'],d['SHA256'],flush=True)
 assert d['Architecture']=='riscv64'
 p=pathlib.Path(d['Filename']).name
 if not pathlib.Path(p).exists():
  subprocess.run(['curl','-fsSL','--max-time','40','--retry','1','https://deb.debian.org/debian/'+d['Filename'],'-o',p],check=True)
 assert hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()==d['SHA256']
 pathlib.Path('package.txt').write_text(b+'\n')
 pathlib.Path('filename').write_text(p)
 break
else:raise Exception('not found')
PY
mkdir -p unpack sysroot/usr/lib/udev/hwdb.d sysroot/etc/udev
ar p "$(cat filename)" data.tar.xz|tar -xJ -C unpack
ls -lh unpack/usr/bin/lsusb
readelf -d unpack/usr/bin/lsusb |grep NEEDED
cp /usr/lib/udev/hwdb.d/*usb*.hwdb sysroot/usr/lib/udev/hwdb.d/
systemd-hwdb --root="$PWD/sysroot" update
ls -lh sysroot/etc/udev/hwdb.bin
"$r/cache/qemu-riscv64-static" ../guest-uhd/lib/ld-linux-riscv64-lp64d.so.1 --library-path ../guest-uhd/lib unpack/usr/bin/lsusb -V
