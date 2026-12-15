#!/bin/sh
export LD_LIBRARY_PATH=/opt/serial-ssh/lib:/opt/oai/lib
export PATH=/opt/serial-ssh/bin:/opt/oai/bin:/sbin:/bin:/usr/sbin:/usr/bin
saved=$(stty -g)
stty raw -echo
printf 'GBUS_PPP_STARTING\n'
/opt/serial-ssh/bin/pppd notty nodetach local nocrtscts noauth noipv6 noccp novj nodefaultroute noproxyarp 10.202.0.2:10.202.0.1 mtu 1400 mru 1400 asyncmap 0 lcp-echo-interval 30 lcp-echo-failure 10 ip-up-script /tmp/gbus-network/ip-up ip-down-script /tmp/gbus-network/ip-down 2>/tmp/gbus-network/pppd.log
stty "$saved"
printf '\nGeneral Bus PPP stopped; returning to Shell.\n'
exec /bin/sh -i
