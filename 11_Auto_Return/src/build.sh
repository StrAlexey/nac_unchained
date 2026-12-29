cd "$(dirname "$0")"; F="-Wall -Wextra -O2 -D_FILE_OFFSET_BITS=64"
arm-linux-gnueabihf-gcc -marm -march=armv7-a -mtune=cortex-a9 -mfpu=neon -static -Wall -Wextra -O2 -U_TIME_BITS -U_FILE_OFFSET_BITS -o ../bin/nacu11-return nacu11-return.c && arm-linux-gnueabihf-strip ../bin/nacu11-return; ls -l ../bin | cut -c20-90; arm-linux-gnueabihf-readelf -n ../bin/nacu11-return | grep -i abi
gcc $F -g -fsanitize=address,undefined -o /tmp/ret-x86 nacu11-return.c && echo x86 ok
