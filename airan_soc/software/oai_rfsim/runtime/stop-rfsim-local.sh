#!/bin/sh
set -eu
export PATH=/opt/oai/bin:$PATH LD_LIBRARY_PATH=/opt/oai/lib
pids=""
for e in /proc/[0-9]*/exe; do
 case $(readlink "$e" 2>/dev/null || true) in
 /opt/oai/bin/nr-softmodem|/opt/oai/bin/nr-uesoftmodem|/opt/oai/bin/ip-probe)
 p=${e#/proc/}; p=${p%/exe}; pids="$pids $p"; kill -TERM "$p" 2>/dev/null || true;;
 esac
done
sleep 3
for p in $pids; do
 case $(readlink "/proc/$p/exe" 2>/dev/null || true) in
 /opt/oai/bin/nr-softmodem|/opt/oai/bin/nr-uesoftmodem|/opt/oai/bin/ip-probe) kill -KILL "$p" 2>/dev/null || true;;
 esac
done
for attempt in $(seq 1 30); do
 available=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
 [ "$available" -ge 800000 ] && break
 sleep 1
done
ip netns del oai-ue 2>/dev/null || true
ip link del oai-rf0 2>/dev/null || true
rm -f /tmp/oai-rfsim/gnb.pid /tmp/oai-rfsim/ue.pid
free -m
