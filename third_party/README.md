# Third-party software in NAC UNCHAINED

NAC UNCHAINED's own code is under the license of this repository (PolyForm Noncommercial 1.0.0). Some programs and libraries of the features also contain code written by others. That code stays under its own license, and the complete texts are in this folder. **The repository's license covers only NAC UNCHAINED's own code: it does not apply to these components and does not restrict or add conditions to their use under their own licenses.** Nobody is charged anything for them. NAC UNCHAINED is not affiliated with, endorsed or sponsored by any of their authors; their names appear here only to identify the components and their licenses.

This folder is not needed on the NAC: no installer uses it.

## Which binary holds which third-party code

Since release v2.0 the files that a feature installs are packed: they are in the `pack.bin` of its folder, and the installer unpacks them on the NAC. A path like `bin/nacu-clusternav` below is the path inside that pack. Two programs lie open in the repository: `06_AA_Proxy_Cluster_Map/bin/nacu06-cpdec`, so that everyone can replace it with a build of their own, and `_framework/nacu-open`. Nothing in this folder is packed.

| Feature | Binary | Third-party code inside | License | Folder |
|---|---|---|---|---|
| 02 | `bin/libnacu02dipo.so` (version 11 and later) | Fraunhofer FDK AAC Codec Library for Android 2.0.3 ("fdk-aac"): its AAC-ELD encoder, unmodified, linked in statically; possibly small inline functions of the libc++ headers it was compiled with | Software License for The Fraunhofer FDK AAC Codec Library for Android; Apache-2.0 WITH LLVM-exception (libc++) | `fdk-aac-2.0.3/`, `llvm/` |
| 02 | `bin/nacu02-bus` | as `nacu-clusternav` | as `nacu-clusternav` | as `nacu-clusternav` |
| 04 | `bin/nacu-clusternav` | musl libc 1.2.5 and helper routines of the Zig 0.13.0 runtime, linked in statically | MIT (musl), MIT (Zig), Apache-2.0 WITH LLVM-exception (routines ported from LLVM) | `musl-1.2.5/`, `zig-0.13.0/`, `llvm/` |
| 05 | `bin/nacu05-touchd` | as `nacu-clusternav` | as `nacu-clusternav` | as `nacu-clusternav` |
| 06 | `bin/nacu06-clustermap` | as `nacu-clusternav` | as `nacu-clusternav` | as `nacu-clusternav` |
| 06 | `bin/nacu06-cpdec` | FFmpeg 9.1: libavcodec (only its H.264 decoder and parser) and libavutil, unmodified, linked in statically; and as `nacu-clusternav` | LGPL-2.1-or-later (FFmpeg); and as `nacu-clusternav` | `ffmpeg-9.1/`, and as `nacu-clusternav` |
| all | `_framework/nacu-open`: unpacks the features during installation, it does not stay on the NAC | as `nacu-clusternav` | as `nacu-clusternav` | as `nacu-clusternav` |
| 06 | `bin/libnacu06dec.so` | h264bsd, the H.264 decoder of the Android Open Source Project, unmodified | Apache-2.0 | `h264bsd/` |

Every other program and library of the features holds only NAC UNCHAINED's own code (checked on 20 December 2026, the programs again on 25 and 27 December 2026). The libraries `lib*.so` use the NAC's own system libraries (glibc 2.18, libgcc_s, OpenSSL and others) at run time. Those come with the NAC's firmware: they are not part of NAC UNCHAINED, and none of their code is copied into it.

## What the licenses ask, and where this is done

**fdk-aac 2.0.3** (`fdk-aac-2.0.3/`):
- the complete text of its license must go with the binary - `fdk-aac-2.0.3/NOTICE`, the file from the upstream archive byte for byte (its checksum matches the copy inside the archive);
- the complete source code must be available free of charge to everyone who gets the binary - `fdk-aac-2.0.3/fdk-aac-v2.0.3.tar.gz`, the upstream source archive byte for byte, kept here so that it does not depend on any other website;
- modified versions must say so - there are none: the binary is compiled from the unmodified source in that archive (`fdk-aac-2.0.3/README.md` says how);
- the name of Fraunhofer may not be used to endorse or promote derived products - it is used here only to name the component and its license;
- no copyright license fees may be charged for using, copying or distributing it - nothing is charged; any voluntary support of NAC UNCHAINED is not a fee for fdk-aac.

**FFmpeg 9.1** (`ffmpeg-9.1/`) - GNU Lesser General Public License 2.1 or later; NAC UNCHAINED uses it under version 2.1:
- the license must go with the program - `ffmpeg-9.1/COPYING.LGPLv2.1`, with FFmpeg's own notes on its licensing `ffmpeg-9.1/LICENSE.md`; both byte for byte from the release archive;
- the complete source code of the library must be available - `ffmpeg-9.1/ffmpeg-9.1.tar.xz`, the release archive byte for byte, with FFmpeg's signature of it;
- changes to the library must be stated - there are none: the libraries were built from the unmodified source in that archive (`ffmpeg-9.1/README.md` says how);
- the program must be relinkable with a modified library - `ffmpeg-9.1/relink/nacu06-cpdec.o`, NAC UNCHAINED's own part of `nacu06-cpdec` as an object file, and the link command in `ffmpeg-9.1/README.md`;
- the terms of the program must allow modifying it for one's own use and reverse engineering for debugging such modifications - for `06_AA_Proxy_Cluster_Map/bin/nacu06-cpdec`, the terms of NAC UNCHAINED allow both.

**h264bsd** (`h264bsd/`) - Apache License 2.0: a copy of the license must go with the library - `h264bsd/LICENSE-2.0.txt`, the standard text of the license. The files were not modified, and no NOTICE file came with them.

**musl libc 1.2.5** (`musl-1.2.5/`) - MIT license: its copyright and permission notice must be included with copies - `musl-1.2.5/COPYRIGHT`, musl's own file byte for byte.

**Zig 0.13.0** (`zig-0.13.0/`) - MIT license for the helper routines that `zig cc` links into the static programs - `zig-0.13.0/LICENSE`, the file of the Zig 0.13.0 distribution byte for byte.

**LLVM Project** (`llvm/`) - Apache License 2.0 with LLVM Exceptions, for libc++ header code and for routines ported from compiler-rt. The exceptions need no notice for such code; the text is here for completeness.

## Patents

The licenses of fdk-aac and FFmpeg grant no patent rights, and the Apache License grants only the patent rights of h264bsd's own contributors. AAC-ELD and H.264 may be covered by patents of others in some countries. NAC UNCHAINED does not grant and cannot grant any patent rights. Whoever installs or uses these programs is responsible for any patent license that may be needed where they are.

## Checksums

`SHA256SUMS` holds the checksums of the 10 files taken over from others byte for byte and of the object file for relinking (`sha256sum -c SHA256SUMS` in this folder checks them).

When a binary is rebuilt with other third-party code, this table and folder are updated with it.
