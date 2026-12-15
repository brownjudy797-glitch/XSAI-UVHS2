#!/bin/bash
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo 'Run with sudo bash'; exit 1; }
p=/home/suat/nexst-uvhs2/airan_soc/software/gbus_network
exec 9>/run/lock/airan-gbus-network.lock
flock -n 9 || { echo 'General Bus network setup is already active'; exit 1; }
ip -4 addr show airancn5g >/dev/null
if ip link show airangbus0 >/dev/null 2>&1; then echo 'General Bus PPP already exists; inspect before restart'; exit 1; fi
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || { echo 'IPv4 forwarding not enabled'; exit 1; }
/usr/local/libexec/airan-serial-ssh/pppd pty "/usr/sbin/runuser -u suat -- /home/suat/.local/opt/uhd-4.6.0.0/bin/python $p/transport.py" 115200 local nocrtscts noauth noipv6 noccp novj nodefaultroute noproxyarp 10.202.0.1:10.202.0.2 ifname airangbus0 mtu 1400 mru 1400 asyncmap 0 updetach lcp-echo-interval 30 lcp-echo-failure 10 ip-up-script "$p/host-ip-up.sh" ip-down-script "$p/host-ip-down.sh" logfile /run/airan-serial-ssh/gbus-pppd.log
ip -4 addr show airangbus0
