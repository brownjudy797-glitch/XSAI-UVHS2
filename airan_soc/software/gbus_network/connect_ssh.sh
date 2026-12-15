#!/bin/bash
exec ssh -C -i "$HOME/.ssh/airan_uart_ed25519" -o IdentitiesOnly=yes -o UserKnownHostsFile="$HOME/.ssh/known_hosts_airan_gbus" -o StrictHostKeyChecking=yes root@10.202.0.2 "$@"
