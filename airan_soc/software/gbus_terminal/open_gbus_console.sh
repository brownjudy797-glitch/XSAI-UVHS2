#!/bin/bash
set -euo pipefail
cd /home/suat/nexst-uvhs2/airan_soc/software/gbus_terminal
exec python3 terminal.py "$@"
