#!/bin/bash
set -euo pipefail
[ "$1" = airangbus0 ] || exit 0
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || { echo "IPv4 forwarding is not enabled" >&2; exit 1; }
forward=(-i airangbus0 -o airancn5g -s 10.202.0.2/32 -d 192.168.70.128/26 -m comment --comment airan-gbus-cn5g -j ACCEPT)
reverse=(-i airancn5g -o airangbus0 -s 192.168.70.128/26 -d 10.202.0.2/32 -m comment --comment airan-gbus-cn5g -j ACCEPT)
iptables -w 5 -C FORWARD "${forward[@]}" 2>/dev/null || iptables -w 5 -I FORWARD 1 "${forward[@]}"
iptables -w 5 -C FORWARD "${reverse[@]}" 2>/dev/null || iptables -w 5 -I FORWARD 1 "${reverse[@]}"
echo GENERAL_BUS_CN5G_FORWARDING_READY
