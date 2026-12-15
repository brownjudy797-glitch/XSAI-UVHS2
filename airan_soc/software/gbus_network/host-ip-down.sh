#!/bin/bash
set -euo pipefail
[ "$1" = airangbus0 ] || exit 0
forward=(-i airangbus0 -o airancn5g -s 10.202.0.2/32 -d 192.168.70.128/26 -m comment --comment airan-gbus-cn5g -j ACCEPT)
reverse=(-i airancn5g -o airangbus0 -s 192.168.70.128/26 -d 10.202.0.2/32 -m comment --comment airan-gbus-cn5g -j ACCEPT)
iptables -w 5 -D FORWARD "${forward[@]}" 2>/dev/null || true
iptables -w 5 -D FORWARD "${reverse[@]}" 2>/dev/null || true
