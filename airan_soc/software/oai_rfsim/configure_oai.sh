#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
r=$PWD
export PATH="$r/host-tools/bin:$PATH"
export QEMU_LD_PREFIX="$r/targetroot"
export CPM_SOURCE_CACHE="$r/cache/cpm"
cmake -S "$r/source" -B "$r/build-rv64" -G Ninja \
 -DCMAKE_TOOLCHAIN_FILE="$r/riscv64-toolchain.cmake" \
 -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCROSS_COMPILE=OFF \
 -DASN1C_EXEC="$r/asn1c-install/bin/asn1c" \
 -DAVX2=OFF -DAVX512=OFF -DCCACHE_ACTIVE=OFF -DT_TRACER=OFF \
 -DCMAKE_DISABLE_FIND_PACKAGE_Git=TRUE
