#!/bin/sh
# Builds ../bin/libnacu11trk.so and ../bin/libnacu11trkp.so on a PC (Debian/Ubuntu: gcc-arm-linux-gnueabihf).
# No C library is linked in: the libraries take what they need from the process they are loaded into (glibc of the NAC).
set -e
cd "$(dirname "$0")"
CC=${CC:-arm-linux-gnueabihf-gcc}; STRIP=${STRIP:-arm-linux-gnueabihf-strip}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for n in nacu11trk nacu11trkp; do
    $CC -marm -O2 -fPIC -Wall -Wextra -Wno-pointer-to-int-cast -Wno-int-to-pointer-cast -fno-stack-protector \
        -U_FORTIFY_SOURCE -U_TIME_BITS -U_FILE_OFFSET_BITS -D_TIME_BITS=32 -D_FILE_OFFSET_BITS=32 -c $n.c -o "$T/$n.o"
    $CC -marm -shared -nostdlib -Wl,--hash-style=both,-z,noexecstack,-soname,lib$n.so -o "$T/lib$n.so" "$T/$n.o" -lgcc
    $STRIP --strip-unneeded "$T/lib$n.so"
    mkdir -p ../bin; cp "$T/lib$n.so" ../bin/
done
ls -l ../bin
