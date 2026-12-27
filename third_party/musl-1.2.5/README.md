# musl libc 1.2.5 in the static programs

These programs are linked statically (`zig cc -target arm-linux-musleabihf -static`, Zig 0.13.0) with musl libc 1.2.5 as Zig 0.13.0 ships it: `02_Wireless_AA_CarPlay/bin/nacu02-bus`, `04_Cluster_Nav_From_Phone/bin/nacu-clusternav`, `05_Speed_And_Touch/bin/nacu05-touchd`, `06_AA_Proxy_Cluster_Map/bin/nacu06-clustermap`, `06_AA_Proxy_Cluster_Map/bin/nacu06-cpdec` and `_framework/nacu-open`.

musl is licensed under the MIT license. `COPYRIGHT` here is musl's own file byte for byte (as in the Zig 0.13.0 distribution, `lib/libc/musl/COPYRIGHT`; SHA-256 `f9bc4423732350eb0b3f7ed7e91d530298476f8fec0c6c427a1c04ade22655af`). musl's source: https://musl.libc.org/ (release 1.2.5).
