# Zig 0.13.0 runtime helpers in the static programs

`zig cc` (Zig 0.13.0) links helper routines of Zig's own runtime (compiler_rt) into the programs it links. Here these are the static programs `02_Wireless_AA_CarPlay/bin/nacu02-bus`, `04_Cluster_Nav_From_Phone/bin/nacu-clusternav`, `05_Speed_And_Touch/bin/nacu05-touchd`, `06_AA_Proxy_Cluster_Map/bin/nacu06-clustermap`, `06_AA_Proxy_Cluster_Map/bin/nacu06-cpdec` and `_framework/nacu-open`.

Zig is licensed under the MIT license. `LICENSE` here is the file of the Zig 0.13.0 distribution byte for byte (SHA-256 `5c537d6853e005298a285d508cff9ac7192cea23576c840d485b2b586a7ff177`). Zig: https://ziglang.org/.

Some compiler_rt routines say in their source comments that they are ported from LLVM's compiler-rt or from musl; their licenses are in `../llvm/` and `../musl-1.2.5/`.

The libraries `lib*.so` are linked with `ld.lld` directly, without Zig's runtime.
