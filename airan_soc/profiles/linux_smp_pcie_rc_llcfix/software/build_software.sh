#!/bin/bash
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
smp=$p/../linux_smp
nice -n 10 "$p/software/build_kernel.sh" "$p" "$smp/build/linux/.config"
grep -Fx CONFIG_SMP=y "$p/build/linux/.config"
grep -Fx CONFIG_NR_CPUS=2 "$p/build/linux/.config"
"$p/software/package_boot.sh"
