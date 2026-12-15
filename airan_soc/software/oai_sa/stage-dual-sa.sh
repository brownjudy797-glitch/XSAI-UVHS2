#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
root=/home/suat/nexst-uvhs2/airan_soc/software
ssh_guest() { timeout 90 bash "$root/gbus_network/connect_ssh.sh" "$@"; }
ip -o -4 address show airangbus0 | grep -F 'peer 10.202.0.2'
ssh_guest 'set -e; test "$(uname -m)" = riscv64; uname -mr; cat /sys/devices/system/cpu/online; grep -qx 0-1 /sys/devices/system/cpu/online; export PATH=/opt/oai/bin:$PATH LD_LIBRARY_PATH=/opt/oai/lib; ip route get 192.168.70.132; ip netns list; grep MemAvailable /proc/meminfo; sha256sum /opt/oai/lib/libdfts.so; test ! -e /tmp/oai-sa/gnb.pid; test ! -e /tmp/oai-sa/ue.pid; umask 077; mkdir -p /tmp/oai-sa; test ! -L /tmp/oai-sa; chmod 700 /tmp/oai-sa'
cd "$root/oai_sa"
test "$(grep -c -- ' --rfsim ' run-sa.sh)" = 2
! grep -Eq -- '--(noS1|phy-test)' run-sa.sh || exit 1
for f in run-sa.sh test-sa-ip.sh ue-sa.conf gnb-sa.conf; do
  sha=$(sha256sum "$f"|cut -d' ' -f1)
  ssh_guest "set -e; umask 077; cd /tmp/oai-sa; cat >$f.part; echo '$sha  $f.part' | sha256sum -c -; mv $f.part $f" < "$f"
done
ssh_guest 'cd /tmp/oai-sa && sh -n run-sa.sh && sh -n test-sa-ip.sh && echo SA_INPUTS_VERIFIED'
