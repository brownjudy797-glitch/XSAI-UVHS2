#!/bin/sh
set -eu
export PATH=/opt/oai/bin:$PATH LD_LIBRARY_PATH=/opt/oai/lib
cd /tmp/oai-sa
[ "$(uname -m)" = riscv64 ]
# ip netns exec bind-mounts the UE resolver onto this file. A fresh
# initramfs may have no mount target at all. Preserve the host resolver.
ue_ns=oai-ue
dns_server=223.5.5.5
prepare_ue_dns() {
    ns_dir=/etc/netns/$ue_ns
    mkdir -p "$ns_dir"
    if [ ! -e /etc/resolv.conf ] && [ ! -L /etc/resolv.conf ]; then
        touch /etc/resolv.conf
    fi
    resolver=$(mktemp "$ns_dir/resolv.XXXXXX")
    printf 'nameserver %s\noptions timeout:30 attempts:2\n' "$dns_server" >"$resolver"
    chmod 644 "$resolver"
    mv -f "$resolver" "$ns_dir/resolv.conf"
    ip netns exec "$ue_ns" cat /etc/resolv.conf | cmp - "$ns_dir/resolv.conf"
}

configure_ue_routes() {
    # OAI's source-based table alone cannot route an unbound DNS query.
    # Use the assigned address, never a previous session's PDU address.
    ue_addr=$(ip -n "$ue_ns" -o -4 addr show scope global |
        awk '$2 ~ /^oaitun_ue[0-9]+$/ {split($4,a,"/"); print $2, a[1]; exit}')
    [ -n "$ue_addr" ] || return 1
    tun=${ue_addr% *}
    ue_ip=${ue_addr#* }
    for dst in "$dns_server" 192.168.70.135 192.168.70.129; do
        ip -n "$ue_ns" route replace "$dst/32" dev "$tun" src "$ue_ip" || return 1
        route=$(ip -n "$ue_ns" route get "$dst") || return 1
        case " $route " in
            *" dev $tun "*"src $ue_ip "*) ;;
            *) echo "Unexpected UE route: $route" >&2; return 1 ;;
        esac
    done
    echo "SA_UE_NETWORK_READY tunnel=$tun src=$ue_ip dns=$dns_server"
}

wait_for_ue_network() {
    # Do not delay the host launcher's NG setup check while the UE registers.
    for attempt in $(seq 1 720); do
        if ! kill -0 "$1" 2>/dev/null || ! kill -0 "$2" 2>/dev/null; then
            echo SA_UE_NETWORK_PROCESS_EXITED >&2
            return 1
        fi
        if configure_ue_routes; then return 0; fi
        sleep 3
    done
    echo SA_UE_NETWORK_TIMEOUT >&2
    return 1
}

if [ "${1:-}" = --configure-network ]; then
    ip -n "$ue_ns" link show lo >/dev/null
    prepare_ue_dns
    configure_ue_routes || { echo 'No usable UE tunnel or route' >&2; exit 1; }
    exit 0
fi


ip route get 192.168.70.132 | grep -q 'src 10.202.0.2'
for e in /proc/[0-9]*/exe; do
 case $(readlink "$e" 2>/dev/null || true) in
 /opt/oai/bin/nr-softmodem|/opt/oai/bin/nr-uesoftmodem) echo 'Previous OAI process exists; stop the baseline first'; exit 1;;
 esac
done
available=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
[ "$available" -ge 750000 ] || { echo "Not enough available RAM: ${available}kB"; exit 1; }
if ip netns list | grep -Eq '^oai-ue( |$)'; then echo 'Old UE namespace exists'; exit 1; fi
ip netns add oai-ue
ip link add oai-rf0 type veth peer name oai-rf1
ip link set oai-rf1 netns oai-ue
ip addr add 10.200.0.1/30 dev oai-rf0
ip link set oai-rf0 up
ip -n oai-ue addr add 10.200.0.2/30 dev oai-rf1
ip -n oai-ue link set lo up
ip -n oai-ue link set oai-rf1 up
prepare_ue_dns
ulimit -c 0
/opt/oai/bin/rfsim-exec /opt/oai/bin/nr-softmodem -O /tmp/oai-sa/gnb-sa.conf --rfsim --rfsimulator.serveraddr server --rfsimulator.wait_timeout 100 --thread-pool -1 > gnb.log 2>&1 </dev/null &
echo $! > gnb.pid
ready=0
for i in $(seq 1 180); do
 kill -0 "$(cat gnb.pid)" 2>/dev/null || { echo 'SA gNB exited; inspect gnb.log'; exit 1; }
 if grep -q 'Received NGSetupResponse from AMF' gnb.log && grep -q 'RF started' gnb.log; then ready=1; break; fi
 sleep 1
done
[ "$ready" = 1 ] || { echo 'NG Setup or RF startup not confirmed'; exit 1; }
echo SA_GNB_NG_SETUP_PASS
ip netns exec oai-ue /opt/oai/bin/rfsim-exec /opt/oai/bin/nr-uesoftmodem -O /tmp/oai-sa/ue-sa.conf --rfsim --rfsimulator.serveraddr 10.200.0.1 -r 24 --ssb 24 --numerology 1 --band 78 -C 3604800000 --thread-pool -1 --num-dl-actors 0 --num-ul-actors 0 > ue.log 2>&1 </dev/null &
ue_pid=$!
echo "$ue_pid" > ue.pid
wait_for_ue_network "$(cat gnb.pid)" "$ue_pid" </dev/null >ue-network.log 2>&1 &
echo SA_PROCESSES_STARTED_NOT_YET_REGISTRATION_OR_PDU_PASS
