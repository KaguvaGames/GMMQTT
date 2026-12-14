#!/bin/bash
# Builds the throwaway test broker on a Mac (arm64): Mosquitto 2.1.2 with its built-in WebSockets, static OpenSSL
# 3.5.10 and cJSON 1.7.19, into ~/Github/GMMQTT_broker/install. Downloaded into ~/Github/GMMQTT_broker/src first
# (2026-12-09, sha256):
#   https://mosquitto.org/files/source/mosquitto-2.1.2.tar.gz        fd905380...
#   https://github.com/openssl/openssl/releases (openssl-3.5.10.tar.gz)  809c7302...
#   https://github.com/DaveGamble/cJSON (v1.7.19)                     7fa616e3...
# Then: bash server.sh certs && bash server.sh start
set -e
B=~/Github/GMMQTT_broker
cd $B/src
export PATH=~/tools/cmake-4.5.1-macos-universal/CMake.app/Contents/bin:$PATH
if [ ! -f $B/openssl/lib/libssl.a ]; then
  tar xzf openssl-3.5.10.tar.gz
  cd openssl-3.5.10
  ./Configure darwin64-arm64-cc no-shared no-tests no-docs --prefix=$B/openssl --libdir=lib > $B/openssl_config.log 2>&1
  make -j8 > $B/openssl_build.log 2>&1
  make install_sw > /dev/null 2>&1
  cd ..
fi
rm -rf mosq_build && mkdir mosq_build && cd mosq_build
cmake ../mosquitto-2.1.2 -DCMAKE_BUILD_TYPE=Release -DOPENSSL_ROOT_DIR=$B/openssl -DOPENSSL_USE_STATIC_LIBS=ON \
  -DWITH_TESTS=OFF -DWITH_DOCS=OFF -DWITH_APPS=ON -DWITH_PLUGINS=OFF -DWITH_CTRL_SHELL=OFF -DWITH_LTO=OFF \
  -DWITH_WEBSOCKETS=ON -DWITH_WEBSOCKETS_BUILTIN=ON -DCMAKE_INSTALL_PREFIX=$B/install -DCMAKE_PREFIX_PATH=$B/cjson -DCJSON_INCLUDE_DIR=$B/cjson/include -DCJSON_LIBRARY=$B/cjson/lib/libcjson.a > $B/mosq_cmake.log 2>&1
make -j8 > $B/mosq_build.log 2>&1
make install > /dev/null 2>&1
ls $B/install/sbin $B/install/bin
echo BUILD_DONE
