#!/bin/bash
# Build the qemu smoke-test executable against the libonigwrap.so produced by
# ci/build-onigwrap.loongarch64.sh in the same working tree.
#
# Usage: build-onigwrap-smoke.sh <target-triple> <output>
set -euo pipefail

TARGET="${1:?usage: $0 <target-triple> <output>}"
OUT="${2:?usage: $0 <target-triple> <output>}"
ROOTFS_DIR="${ROOTFS_DIR:-/crossrootfs/loongarch64}"

clang --target="$TARGET" --sysroot="$ROOTFS_DIR" -O2 -fuse-ld=lld \
    -I./buildprefix/include -I./onigwrap \
    ci/smoke-onigwrap.c \
    -L. -lonigwrap -Wl,-rpath,'$ORIGIN' \
    -o "$OUT"
