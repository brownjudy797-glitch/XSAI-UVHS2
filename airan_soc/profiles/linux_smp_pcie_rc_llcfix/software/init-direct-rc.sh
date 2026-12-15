#!/bin/sh
export PATH=/sbin:/bin:/usr/sbin:/usr/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mkdir -p /dev/pts /run /tmp
mount -t devpts devpts /dev/pts
mount -t tmpfs tmpfs /tmp
mount -t tmpfs tmpfs /run
/bin/busybox --install -s /bin
echo 'AIRAN PCIe RC bring-up'
uname -a
cat /proc/cpuinfo
# Independent PTY over the General Bus Boot RAM window. Keep UART available.
(
    while true; do
        /usr/bin/gbus_shell >/tmp/gbus-shell.log 2>&1
        sleep 2
    done
) </dev/null >/dev/null 2>&1 &
while true; do
    /bin/busybox setsid /bin/busybox cttyhack /bin/sh
done
