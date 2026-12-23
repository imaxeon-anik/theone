#!/bin/sh
# Fetches the sherpa-onnx v2.0.4 header and aarch64 libraries (Apache-2.0) into
# voice/sherpa-onnx/, checking each file against a pinned checksum.
set -eu

VERSION=v2.0.4
LIBS=sherpa-onnx-$VERSION-linux-aarch64-shared-cpu-lib
LIBS_SHA=1d2aa0aa974438cca101bb7cbf54995bf305ac0f6992d058f2b3fe29b5c2008c
HEADER_SHA=584fab7e0a2e5efc2655fcf181f5949bf2fb506fbec0994c042cdf57b3ed277b
LICENSE_SHA=cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30

cd "$(dirname "$0")/../voice"
rm -rf sherpa-onnx
mkdir -p sherpa-onnx/include/sherpa-onnx/c-api sherpa-onnx/lib
cd sherpa-onnx

check() {
    echo "$2  $1" | shasum -a 256 -c - >/dev/null || { echo "checksum mismatch: $1" >&2; exit 1; }
}

curl -sfL -o libs.tar.bz2 https://github.com/k2-fsa/sherpa-onnx/releases/download/$VERSION/$LIBS.tar.bz2
check libs.tar.bz2 $LIBS_SHA
tar -xjf libs.tar.bz2 --strip-components=2 -C lib \
    $LIBS/lib/libsherpa-onnx-c-api.so $LIBS/lib/libonnxruntime.so
rm libs.tar.bz2

curl -sfL -o include/sherpa-onnx/c-api/c-api.h \
    https://raw.githubusercontent.com/k2-fsa/sherpa-onnx/$VERSION/sherpa-onnx/c-api/c-api.h
check include/sherpa-onnx/c-api/c-api.h $HEADER_SHA

curl -sfL -o LICENSE https://raw.githubusercontent.com/k2-fsa/sherpa-onnx/$VERSION/LICENSE
check LICENSE $LICENSE_SHA
echo "sherpa-onnx $VERSION ready in voice/sherpa-onnx"
