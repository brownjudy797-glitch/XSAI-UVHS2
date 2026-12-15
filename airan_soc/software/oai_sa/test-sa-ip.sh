#!/bin/sh
set -eu
export PATH=/opt/oai/bin:$PATH LD_LIBRARY_PATH=/opt/oai/lib
grep -q "Received Registration Accept with result 3GPP" /tmp/oai-sa/ue.log
grep -q "Received PDU Session Establishment Accept, UE IPv4:" /tmp/oai-sa/ue.log
ip -n oai-ue -4 addr show
ue_ip=$(ip -n oai-ue -o -4 addr show | awk '$2 ~ /^oaitun/ {split($4,a,"/"); print a[1]; exit}')
tun=$(ip -n oai-ue -o -4 addr show | awk '$2 ~ /^oaitun/ {print $2; exit}')
[ -n "$tun" ] && [ -n "$ue_ip" ] || { echo PDU_TUN_NOT_READY; exit 1; }
case "$ue_ip" in 12.1.1.*) ;; *) echo UNEXPECTED_UE_ADDRESS; exit 1;; esac
[ "$(readlink /proc/self/ns/net)" != "$(ip netns exec oai-ue readlink /proc/self/ns/net)" ]
for dst in 192.168.70.135 192.168.70.129; do
 ip -n oai-ue route replace "$dst/32" dev "$tun" src "$ue_ip"
 route=$(ip -n oai-ue route get "$dst" from "$ue_ip")
 echo "$route"
 echo "$route" | grep -q "dev $tun"
done
echo "SA_USER_PLANE_PATH ue=$ue_ip tunnel=$tun"
if ! ip netns exec oai-ue ping -c 3 -i 5 -W 120 -I "$tun" 192.168.70.135 > /tmp/oai-sa/ping-ext-dn.log 2>&1; then
 cat /tmp/oai-sa/ping-ext-dn.log; exit 1
fi
cat /tmp/oai-sa/ping-ext-dn.log
grep -Eq "3 packets transmitted, 3 (packets )?received" /tmp/oai-sa/ping-ext-dn.log
ip netns exec oai-ue /opt/oai/bin/ip-probe client "$ue_ip" 192.168.70.129
ip -n oai-ue -s link show "$tun"
echo SA_CORE_IP_AND_UDP_PAYLOAD_PASS
