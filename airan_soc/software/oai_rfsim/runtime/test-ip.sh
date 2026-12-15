#!/bin/sh
set -eu
export PATH=/opt/oai/bin:$PATH LD_LIBRARY_PATH=/opt/oai/lib
cd /opt/oai
timeout 240 sh -c 'until grep -q "UE synchronized!" /tmp/oai-rfsim/ue.log; do sleep 2; done'
ip route get 10.0.1.2 from 10.0.1.1 | tee /tmp/oai-rfsim/root-route.log
grep -q 'dev oaitun_enb1' /tmp/oai-rfsim/root-route.log
ip -n oai-ue route get 10.0.1.1 from 10.0.1.2 | tee /tmp/oai-rfsim/ue-route.log
grep -q 'dev oaitun_ue1' /tmp/oai-rfsim/ue-route.log
ip -n oai-ue rule show
ip -n oai-ue route show table 9999
rootns=$(readlink /proc/self/ns/net)
uens=$(ip netns exec oai-ue readlink /proc/self/ns/net)
[ "$rootns" != "$uens" ]
echo "NETWORK_ISOLATION_PASS root=$rootns ue=$uens"
# Synchronization is earlier than a usable user-plane path on a slow CPU.
ready=0
for attempt in 1 2 3; do
 if ping -c 1 -W 60 -I oaitun_enb1 10.0.1.2; then ready=1; break; fi
 sleep 5
done
[ "$ready" = 1 ] || { echo USER_PLANE_NOT_READY; exit 1; }
echo USER_PLANE_REACHABILITY_READY
zero_before=$(grep -c 'received all 0 pdu' /tmp/oai-rfsim/ue.log || true)
rb_before=$(grep -c 'SDU sent to unknown RB' /tmp/oai-rfsim/gnb.log || true)
echo "STARTUP_DIAGNOSTICS zero_pdu=$zero_before unknown_rb=$rb_before"
[ "$rb_before" = 0 ]
./bin/ip-probe server 10.0.1.1 > /tmp/oai-rfsim/udp-root.log 2>&1 &
s1=$!
ip netns exec oai-ue ./bin/ip-probe server 10.0.1.2 > /tmp/oai-rfsim/udp-ue.log 2>&1 &
s2=$!
trap 'kill "$s1" "$s2" 2>/dev/null || true' EXIT
sleep 2
kill -0 "$s1"; kill -0 "$s2"
ping -c 3 -i 5 -W 60 -I oaitun_enb1 10.0.1.2
ip netns exec oai-ue ping -c 3 -i 5 -W 60 -I oaitun_ue1 10.0.1.1
./bin/ip-probe client 10.0.1.1 10.0.1.2
ip netns exec oai-ue ./bin/ip-probe client 10.0.1.2 10.0.1.1
cat /tmp/oai-rfsim/udp-root.log /tmp/oai-rfsim/udp-ue.log
ip -s link show oaitun_enb1
ip -n oai-ue -s link show oaitun_ue1
cat nrMAC_stats.log
zero_after=$(grep -c 'received all 0 pdu' /tmp/oai-rfsim/ue.log || true)
rb_after=$(grep -c 'SDU sent to unknown RB' /tmp/oai-rfsim/gnb.log || true)
echo "FINAL_DIAGNOSTICS zero_pdu=$zero_after unknown_rb=$rb_after"
[ "$zero_after" = "$zero_before" ] && [ "$rb_after" = 0 ]
echo RFSIM_IP_BIDIRECTIONAL_PASS
