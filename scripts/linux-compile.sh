#!/bin/bash -xe
#

DESTDIR="$(pwd)/linux-inst"
export PKG_CONFIG_PATH="${DESTDIR}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

# set defaults
[ -z "${CLEAN}" ] && CLEAN=1
[ -z "${STRIP}" ] && STRIP=1
[ -z "${DEBUG}" ] && DEBUG=0
[ -z "${PROFILE}" ] && PROFILE=0
[ -z "${JOBS}" ] && JOBS=2

export CXXFLAGS=""

if [ ${DEBUG} -eq 1 ]; then
    CXXFLAGS+=" -ggdb -g3 -Wall"
    STRIP=0
fi

if [ ${PROFILE} -eq 1 ]; then
    CXXFLAGS+=" -pg"
fi

# clean destdir
rm -rf "${DESTDIR}"

cd ibrcommon
if [ ${CLEAN} -eq 1 ]; then
    [ -f Makefile ] && make clean
    bash autogen.sh
    ./configure --prefix="${DESTDIR}" --with-openssl --with-lowpan
fi
make -j"${JOBS}"
make install
cd ..

cd ibrdtn/ibrdtn
if [ ${CLEAN} -eq 1 ]; then
    [ -f Makefile ] && make clean
    bash autogen.sh
    ./configure --prefix="${DESTDIR}" --with-compression
fi
make -j"${JOBS}"
make install
cd ..

cd daemon
if [ ${CLEAN} -eq 1 ]; then
    [ -f Makefile ] && make clean
    bash autogen.sh
    ./configure --prefix="${DESTDIR}" --with-curl --with-sqlite --with-tls
fi
make -j"${JOBS}"
make install
cd ..
cd ..

if [ ${STRIP} -eq 1 ]; then
# strip binaries
BINARIES="sbin/dtnd"
for BINARY in ${BINARIES}; do
    strip "${DESTDIR}/${BINARY}"
done
fi

