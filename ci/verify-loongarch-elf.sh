#!/bin/bash
# Verify the ABI and libc baseline of a LoongArch64 libonigwrap.so.
#
# Usage: verify-loongarch-elf.sh <lns8|lns23|musl> <path-to-libonigwrap.so>
set -euo pipefail

ABI="${1:?usage: $0 <lns8|lns23|musl> <so>}"
SO="${2:?usage: $0 <lns8|lns23|musl> <so>}"

case "$ABI" in
    lns8)
        EXPECTED_FLAGS=0x3
        MAX_GLIBC=2.28
        EXPECTED_NEEDED=libc.so.6
        ;;
    lns23)
        EXPECTED_FLAGS=0x43
        MAX_GLIBC=2.38
        EXPECTED_NEEDED=libc.so.6
        ;;
    musl)
        EXPECTED_FLAGS=0x43
        MAX_GLIBC=
        EXPECTED_NEEDED=libc.musl-loongarch64.so.1
        ;;
    *)
        echo "unknown ABI: $ABI (expected lns8, lns23 or musl)" >&2
        exit 2
        ;;
esac

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

[ -f "$SO" ] || fail "missing $SO"

machine="$(LC_ALL=C readelf -h "$SO" | sed -n 's/^ *Machine: *//p')"
flags="$(LC_ALL=C readelf -h "$SO" | sed -n 's/^ *Flags: *//p')"

case "$machine" in
    LoongArch*) ;;
    *) fail "machine is '$machine', expected LoongArch" ;;
esac
case "$flags" in
    *"$EXPECTED_FLAGS"*) ;;
    *) fail "ELF flags are '$flags', expected $EXPECTED_FLAGS" ;;
esac

max_glibc=""
if [ -n "$MAX_GLIBC" ]; then
    max_glibc="$(objdump -T "$SO" | grep -oE 'GLIBC_[0-9.]+' | sed 's/^GLIBC_//' | sort -Vu | tail -n 1 || true)"
    if [ -n "$max_glibc" ]; then
        highest="$(printf '%s\n%s\n' "$max_glibc" "$MAX_GLIBC" | sort -V | tail -n 1)"
        [ "$highest" = "$MAX_GLIBC" ] || fail "max GLIBC $max_glibc exceeds the $MAX_GLIBC baseline"
    fi
else
    if objdump -T "$SO" | grep -q 'GLIBC_'; then
        fail "musl library references GLIBC symbols"
    fi
fi

needed="$(LC_ALL=C readelf -d "$SO" | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p')"
[ -n "$needed" ] || fail "no NEEDED entries"
for lib in $needed; do
    [ "$lib" = "$EXPECTED_NEEDED" ] || fail "unexpected NEEDED '$lib' (expected $EXPECTED_NEEDED)"
done

echo "verified $SO"
echo "  abi:     $ABI"
echo "  flags:   $flags"
echo "  glibc:   ${max_glibc:-<none>} (baseline ${MAX_GLIBC:-n/a})"
echo "  needed:  $(echo "$needed" | tr '\n' ' ')"
