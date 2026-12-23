# 12 — CarPlay Cover

> **Port to firmware 44.06.44.22** (added to this feature). The text below is the original, written for 44.07.33.32; on 44.06 the places are:
> `ExportProtocol` `0x56c8` (`beq 0xd8c0` becomes `beq 0xd788`); `libiap.so` `0x8694` (same as 44.07).
> Factory SHA-256: `ExportProtocol` `ba4874f91bce3e127e2bb9fbc24e4421df7e64fd25bc26ff5c1e81923ca8ae7b`, `libiap.so` `4c3e592a5fc05b029b24d7d7ede8acd84b627229f31a822ac39931266ec57795`.
> Found by static comparison and checked on a bench only. **Never run on a car with 44.06.**

The album cover of the **current** CarPlay track, on the instrument cluster and on the NAC's Music screen. Installation and removal are described in the [main README](../README.md). It is meant to be used with feature 10 (title, artist and album on the cluster): 10 gives the text, 12 gives the picture.

**Tested by hand on one car** (Peugeot 3008 GT 2021, firmware 44.07.33.32, iPhone with iOS 26, together with feature 10): after installing and rebooting, the cover is shown and changes from track to track, both on the cluster and on the Music screen. What was and was not checked, and how, is listed below.

## What it changes

Two bytes in two files. They are two separate causes of one symptom, each with its own switch in `config`:

| Switch | File | Place | Was → becomes | What it fixes |
|---|---|---|---|---|
| `CLUSTER_COVER` | `/usr/bin/ExportProtocol` (sends pictures and texts to the cluster) | `0x4930` (address `0xc930`) | `7c` → `2e`, i.e. `beq 0xcb28` → `beq 0xc9f0` | a picture path **without a dot** takes the same way as a path with an extension, so the cover reaches the cluster |
| `COVER_FRESH` | `/usr/lib/libiap.so` (the iAP library of `ipod-player`) | file `0x8694` (address `0x34f48694`) | `00` → `01`, i.e. `mov r9,#0` → `mov r9,#1` | the "cached" answer names the file by transfer number instead of `0_artwork`, so the cover does not stick to the first one |

Each place works on its own: `CLUSTER_COVER` without `COVER_FRESH` gives the cluster the same cover the Music screen shows (which may be an old one); `COVER_FRESH` without `CLUSTER_COVER` fixes only the Music screen. Together both show the cover of the current track. The installer refuses to write anything if **either** place is not the known factory one.

## Why the cluster has no cover (`CLUSTER_COVER`)

Found by reading the code (**static**) and checked on the car in parts:

1. The picture handler in `ExportProtocol` looks for a dot in the path (`strrchr(path, '.')`). With no dot it logs `Can not find extension`, returns −22 and does nothing more. With the extension `.tga` the file is read as it is. With any other extension it runs `/usr/bin/convert -resize 300x300> "<path>" /tmp/picture.tga`, reads the result, deletes `/tmp/picture.tga` and sends the data to the cluster.
2. An iPhone cover lies in `/tmp/mms/ipod_<id>/<number>_artwork`. There is no dot in this path (from the bytes in a DLT log: a 48-character path, no `2e` in it). `libiap` builds the name with the template `%s/%d_artwork%s`, and in this firmware the last `%s` is always an empty string.
3. So after every `Handle picture conversion: type: 04 …` line the log shows nothing about the picture.

One byte sends the path without a dot into the `convert` branch. Paths **with** a dot go exactly as before. Paths without a dot always ended in the error before, so nothing that worked is broken.

## Why the cover is "random" (`COVER_FRESH`)

**On the car (DLT and files):** after a track change `/tmp/mms/ipod_<id>/0_artwork` stayed the same (228848 bytes, same time, same md5). The log still said "Got album art …/0_artwork, size: 296326", while the right cover lay in `137_artwork` (296326 bytes). Running `0_artwork` through `convert` by hand gives the same old picture as on the Music screen. So the **file itself is stale**, not a UI cache.

**By the code (static):** after a track change the NAC asks for the cover twice.

1. First call: a new transfer, file `<transfer number>_artwork`, correct.
2. Second call: `libiap` logs "using cached artwork" and builds the path from the **track** number (always 0 for CarPlay): `…/0_artwork`.
3. Before writing, `libiap` checks `stat`: if the file exists and is not empty, the write is **skipped** (the length of the fresh cache is still returned). So `0_artwork` is created once, with the first track of the session, and never updated.

The Music screen and the export to the cluster both get the second answer.

In the "cached" branch the code sets `r9 = 0` and builds the name from the track (`%s/%llu_artwork%s`). The patch sets `r9 = 1`. Then the check at `0x34f48a5c` passes and the code **reads the flag in memory once more**: if it equals 1, the name is built from the transfer number (`%s/%d_artwork%s`, e.g. `134_artwork`). This is the **same code** that already runs at every first call (which is why the first call returns the right file). The flag is 1 when the last cover download ended successfully; then the second answer points to the same unique file as the first. If that file is missing, the library writes it from its cache (as it used to do for `0_artwork`). If the flag is 0 everything goes as in the factory library.

## What was checked

- **Static, ExportProtocol.** The factory file has `7c 00 00 0a` at `0x4930`, the patched one `2e 00 00 0a`. The patched file was disassembled again: `beq 0xc9f0`, the target is the start of the `stat` → `convert` branch; the register state there is the same as when entering from the normal path (checked by reading the code).
- **Static, libiap** (`tools/libiap_cover_proof.py` repeats the check from scratch). The four places that read and write the flag (`0x34f486e8` read, `0x34f4871c` reset to 0, `0x34f489f0` set to 1, `0x34f48a6c` read again) resolve through their literal pools to **one cell**, `0x34f635f0`. A scan of the whole `.text` for any `[Rn,#-0xdc0]` access and for `sub/add …,#3520` found only these four. The one similar access (`0x34f49d6c`, `str r5,[r11,#-0x160]`) is in another function where `r11` is a frame pointer. Only the branch "Album art retrieved with success" sets the flag to 1; only the entry of the non-cached branch resets it. Two paths lead to `0x34f48694` (a jump from `0x34f4868c` and a fall-through from `0x34f48690`); both are the end of the cached branch. The format strings were read from the file (`%s/%d_artwork%s`, `%s/%llu_artwork%s`, empty suffix); `snprintf` gets a buffer size of `strlen(dir)+40`, so there is no overflow.
- **On the car (read-only).** `convert -resize 300x300> …/0_artwork /tmp/picture_test.tga` run by hand on the NAC turns the extension-less JPEG into a valid 300×300, 24-bit TGA of 270018 bytes, exactly the size `ExportProtocol` is ready to read.
- **On the car (result of the install, seen on the car).** The cover of the current track is shown and changes from track to track on the cluster and on the Music screen. DLT output and `ls /tmp/mms/` of that run were not captured, so the file names in the `Got album art` lines were not compared line by line.
- **Bench.** 90 checks under both dash and bash, on a copy of the 44.07.33.32 file system: install, undo, working together with 10 and 11 in any order, a foreign byte or a foreign size in either of the two files (the install refuses and does not touch the other file either), partial copy failures, no free space, all combinations of the two switches, mixed states, the modes of `/`. The disassembler confirms for both files that exactly one instruction changes.

## What was **not** checked

- **The patched code was not run under an emulator**, so there is no execution trace; the confirmation is the result on the car, not an execution log. Which of the two patches does what on its own was not checked on the car (both were installed together).
- The line `Can not find extension` was **not seen** in a live DLT log: the capture on the car used a filter that did not catch it. The cause is derived from the code and the bytes of the path.
- **Wired iPod.** It names files by track number and repeats the request for the same track. With the `libiap` patch the second answer gets the transfer-number name with the same data. This path was not tested with a wired iPod.
- **Transfer number wrap-around.** The transfer number is stored in one byte: it repeats after 256 transfers. If a `<number>_artwork` file from the previous round is still there, `libiap` will not overwrite it (as in the factory library for the first call). This is not a new problem, but the feature does not solve it. A reboot of the NAC clears `/tmp`.
- **The first track after boot.** The first call may return `0_artwork` (right for this track, the file is created for the first time) and the second returns `<number>_artwork`. This is normal.
- **Load.** `convert` runs synchronously and `ExportProtocol` waits for it. The cover file is about 340 KB, 600×600; the conversion takes a fraction of a second. The program itself skips files over 5 MB.
- **Safety.** The path is put into the command line `convert "<path>"`. It consists of `/tmp/mms/ipod_<phone identifier>/<number>_artwork`, where the identifier comes from the connected iPhone. This is what the program already does for paths that have an extension; the feature only extends it to a path without a dot.
- **Android Auto.** `ExportProtocol` changes only for paths without a dot (Android Auto covers are `.png` files), and `libiap` is used only by `ipod-player`. Both were checked by reading, not on a car with an Android phone.

## How to check after installing

Reboot the NAC, connect the phone, change a few tracks (better from different albums). Then over SSH:

```
ls -la /tmp/mms/ipod_*/
mkdir -p /tmp/keep && cp /tmp/dltoffline/*.dlt /tmp/keep/
for f in /tmp/keep/*.dlt; do dlt-convert -a "$f"; done | grep -E 'Get Artwork|cached artwork|Got album art|Convert picture|xtension' | cut -c1-220 | tail -16
rm -rf /tmp/keep
```

Expected:
- the `Got album art …` lines end with `<number>_artwork`, not `0_artwork`, and the number changes from track to track;
- there are `Convert picture from path` and `Convert picture size` lines and **no** `Can not find extension` line;
- the cover on the Music screen matches the song; what the cluster shows you will see for yourself.

## Together with feature 06

Feature 06 checks `libiap.so` as a whole before it puts the CarPlay manoeuvres on the cluster. From its version 13 it knows the byte changed here. An **older 06** (NAC UNCHAINED 1.5) does not: after the reboot the manoeuvres are gone, and `/tmp/nac-unchained.log` says `libiap.so or ipod-player is not a known one`. Nothing else is affected. Install 06 from this folder too (your settings are kept): `sh 06_AA_Proxy_Cluster_Map/install.sh`. The installer of 12 says so when it finds an older 06.

## If something behaves oddly

SSH does not depend on the cluster or the player. If one thing is wrong, switch off **only that one** (the switches are independent):

```
sed -i 's/^COVER_FRESH=1/COVER_FRESH=0/' /opt/nac-unchained/features/12-carplay-cover/config
sh /opt/nac-unchained/features/12-carplay-cover/feature-apply.sh
reboot
```

(`CLUSTER_COVER` is the same for ExportProtocol.) To switch both off: `touch /opt/nac-unchained/features/12-carplay-cover/DISABLED` and `reboot`. Or remove: `sh 12_CarPlay_Cover/uninstall.sh`. Emergency copies of the factory files: `/opt/nac-unchained/backup/12-carplay-cover/ExportProtocol` and `…/libiap.so`.

If CarPlay stops connecting at all while the feature is installed: switch `COVER_FRESH` off (commands above) and reboot the NAC. The patch only affects how the cover file name is built, but the library is shared by all of CarPlay.

## How it works

Same as features 03, 10 and 11: a check by file size and the md5 of 32 bytes around the place, a refusal before writing if **any** place is not the known one, writing into a copy next to the file and `mv` (the running program keeps reading the old file; the new one is picked up after a reboot), undo of only our own byte, an emergency copy on the NAC, and a repeat at every boot that writes nothing when everything is in place. If one of the two places cannot be written (copy failure, no space), the other is still applied and the installer says "NOT INSTALLED COMPLETELY".

## Before installing: keep factory copies on your computer

```
mkdir -p ~/stock-backup
scp root@<NAC>:/usr/bin/ExportProtocol ~/stock-backup/
scp root@<NAC>:/usr/lib/libiap.so ~/stock-backup/
shasum -a 256 ~/stock-backup/ExportProtocol ~/stock-backup/libiap.so
```

Factory SHA-256 for 44.07.33.32:

| File | Factory | After the install |
|---|---|---|
| `ExportProtocol` (49512 bytes) | `d7b2c6d41fc83c00e70f3d17c2f858ab9b9f4c7cd00ab00710a1ad51f568a42f` | `b3a35f60ee242e5072e09f3588be6f84550b283d5133c0e0eeb50d59a3ec042b` |
| `libiap.so` (110312 bytes) | `333193f1fa1546dc524bebdb438c00e7abc5d73a444283244c28907fc2bfcf2a` | `7a02d5a57f63d593a512197d79b221b42b81da18d5503aca3591f1ce8c767def` |

After the install each file differs from the factory one by exactly one byte.

## Install, switch off, remove

```
sh 12_CarPlay_Cover/payload/feature-apply.sh --check   # changes nothing
sh 12_CarPlay_Cover/install.sh                         # or: sh install-all.sh 10 12
sh 12_CarPlay_Cover/uninstall.sh
sh 12_CarPlay_Cover/check-clean.sh                     # after removal and a reboot, read-only
```

State on the NAC: `sh /opt/nac-unchained/features/12-carplay-cover/feature-apply.sh --status`.
A reboot is needed after installing or removing: the program and the library are read at start.

`tools/libiap_cover_proof.py` is not installed on the NAC; it is a read-only script for a PC (`python3 -I libiap_cover_proof.py libiap.so`) that repeats the static checks above on a copy of `/usr/lib/libiap.so`, factory or patched.
