#!/bin/bash
# Build libonigwrap.so for LoongArch64 inside one of the slim cross images.
#
# Usage: build-onigwrap.loongarch64.sh <target-triple> <output-so>
#
# The caller runs this script inside a
# ghcr.io/chenguohui/dotnet-buildtools-prereqs-docker:azurelinux-3.0-llvm-*-cross-loongarch64-*
# image, which provides clang/lld, the target sysroot, autotools and binutils.
set -euo pipefail

TARGET="${1:?usage: $0 <target-triple> <output-so>}"
OUT="${2:?usage: $0 <target-triple> <output-so>}"
ROOTFS_DIR="${ROOTFS_DIR:-/crossrootfs/loongarch64}"

export CC=clang
export CFLAGS="--target=$TARGET --sysroot=$ROOTFS_DIR -O2 -fPIC"
export LDFLAGS="--target=$TARGET --sysroot=$ROOTFS_DIR -fuse-ld=lld -s"
export AR=ar
export RANLIB=ranlib
export STRIP=strip

mkdir -p buildprefix

pushd oniguruma
if [ -f Makefile ]; then
    make distclean
fi
# -f is needed for release tarballs whose config.sub predates LoongArch;
# the vendored patch covers environments where autoreconf does not replace it.
autoreconf -fi
./configure --enable-shared=no --with-pic=yes \
    --host="$TARGET" --prefix="$(realpath ../buildprefix)"
make -j"$(nproc)"
make install
popd

$CC $CFLAGS $LDFLAGS -shared onigwrap/onigwrap.c \
    -I./buildprefix/include -L./buildprefix/lib -lonig -o "$OUT"
