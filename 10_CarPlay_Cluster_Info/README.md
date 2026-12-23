# 10 — CarPlay Track On Cluster

> **Port to firmware 44.06.44.22** (added to this feature). The text below is the original, written for 44.07.33.32; on 44.06 the places are different:
> `libMediaAppLogic.so.1.0.0` `0x160288`, `0x129960`, `0x1299b8`; `ExportController` `0x18bec`.
> Factory SHA-256: `libMediaAppLogic` `fee4091c779812ac9d6464dfb2ad9025744224c0321b2f5605cc9a632fae120d`, `ExportController` `998692b4363552f7d94e7b8194d9bee88a189635bf6f129d6834934cd48e31d7`.
> Found by static comparison and checked on a bench only. **Never run on a car with 44.06.**

The title, album and artist of the CarPlay track on the instrument cluster. Installation and removal are described in the [main README](../README.md). The album **cover** on the cluster comes from feature 12, which is meant to be installed together with this one.

**Tested by hand on one car** (Peugeot 3008 GT 2021, firmware 44.07.33.32, iPhone with iOS 26): the cluster shows the CarPlay track title, album and artist; the source is labelled "iPod". For comparison on the same car: native Android Auto shows cover, title, album and artist; the radio shows 3 lines; the factory CarPlay showed "iPod" with an empty note and no track information. With feature 12 the cover is shown too.

## What it changes

4 instructions in 2 files, all together or none (some of them do nothing useful alone):

| File | Place | Was → becomes | Meaning |
|---|---|---|---|
| `libMediaAppLogic.so.1.0.0` | `0x16063c` | `beq` → `nop` | CarPlay is no longer skipped when the music sources are exported |
| `libMediaAppLogic.so.1.0.0` | `0x129d14` | `mov lr, #14` → `#12` | the export cell of Baidu Carlife is given to CarPlay… |
| `libMediaAppLogic.so.1.0.0` | `0x129d6c` | `bl …` → `bl …` | …and an Android Auto export adapter is created in it, not a Carlife one |
| `ExportController` | `0x18be8` | `mov r5, #9` → `#3` | CarPlay is exported as source 3, the same as the iPod, under which the track really leaves the NAC |

Side effect: the cluster may label CarPlay music as "iPod".

Side effect: Baidu Carlife loses its export cell, so a Carlife track would not be sent to the cluster (read from
the code, not tried: Carlife is not used on a European car).

Note: during the tests the Music screen sometimes showed a cover from an earlier track. That is not caused by this feature: the cover file itself was stale, because of how `libiap` names it. Feature 12 fixes it.

## Why source 3 (found in a DLT log)

The first build of this feature exported CarPlay as source 10 (= Android Auto). It installed cleanly, but the cluster then said "Android Auto" with an empty note and no title, artist or cover.

The cause was found in the DLT log of the unit itself (CarPlay playing, two track changes). The track data does arrive: `parseMetadataAudio … mms:Title = …`, artist and album are not empty. But it leaves like this: `DNHDisplay::setBasicMetadata deviceType= 4 , sourceType= 0` → `ExportComponentAdapterDNH::setTrackName deviceType 4 , sourceType 0 , ret 1`. Device type 4 is the **iPod**, not 12 (CarPlay) and not 13 (Android Auto): the function `convertMediaType` turns any MMS iPod device (`0x401`) into 4 and cannot return 12, and `exportStatusInformation` asks for the type again by UUID (`0x160788`) just before sending and uses that one. So the key `(4,0)` is the iPod adapter, and an adapter on `(12,0)` is not used. Meanwhile `ExportController` told the cluster that the active source was 10: the track left under one source number while the cluster waited for another. Exporting CarPlay under the iPod's own ID (3) fixes this.

**Not known:**
- Whether the three places in `libMediaAppLogic` are needed at all: by the log the track goes through the iPod adapter anyway, so they probably do nothing. They stayed because they are the state that was proven to load on the car, and the car result differs from it by exactly one value. They can be dropped in a separate step.
- The CarPlay cell and the iPod cell now hold the same number, 3. If `ExportController` looks cells up by value somewhere, they could be confused. It is only a number in the cluster protocol, not code: the worst likely outcome is that the cluster shows nothing or the wrong label, and `uninstall.sh` rolls it back.
- Android Auto: this feature was checked by reading the code (only source type 12 changes; the Android Auto cell, `+0xa0 = 10`, is untouched), not on a car with an Android phone.

**Upgrading from the first build.** The installer recognises the state of that first build (`old` in `--status`) and changes one instruction in it; running `install.sh` again changes nothing more. If the upgrade is interrupted, what remains is not a dangerous mix (the first build's `ExportController` without the other patches), and the next boot or a repeated run completes it. If you prefer not to carry this state, the `EXC_V1` handling can be dropped from `payload/feature-apply.sh`.

## How it works (as in feature 03)

- Every place is checked by file size and the md5 of 32 bytes of code around it. If even one does not match, the **installer refuses before any write** (`--check`).
- Bytes are written into a copy next to the file, the copy is checked, then `mv` replaces the file. Mode and owner are kept (`cp -p`).
- If any of the 4 places cannot be written, the ones already written are rolled back and both files stay factory.
- Only our own bytes are undone. A place that is neither the factory code nor ours is not touched, and the output says so.
- Emergency copies of the files as the first run saw them: `/opt/nac-unchained/backup/10-carplay-cluster-info`.
- At every boot `nac-unchained.service` runs `feature-apply.sh` again. If everything is in place it writes nothing.

Differences from the code of feature 03 (small, checked on the bench):
- `install.sh` first runs `feature-apply.sh --check` and refuses, writing nothing, if the places are not the known ones;
- the free space for all 4 places together is checked before the first write (about 15 MB on the first install: the running program keeps the old 4.4 MB `libMediaAppLogic` on the disk until the reboot, and the emergency copy needs room too). With less, nothing is patched;
- the emergency copy is made through a temporary name, so an interrupted copy is not taken for a finished one;
- if `/` was read-only before the write, it is made writable and stays so until the reboot;
- `uninstall.sh` returns our bytes even when the feature folder on the NAC is already gone (it copies `feature-apply.sh` back, switched off, and runs it).

## Before installing: keep factory copies on your computer

The emergency copies live on the NAC itself. Keep the factory files on your computer too:

```
mkdir -p ~/stock-backup
scp root@<NAC>:/usr/lib/ovip/Media/libMediaAppLogic.so.1.0.0 root@<NAC>:/usr/bin/ExportController ~/stock-backup/
shasum -a 256 ~/stock-backup/*
```

Factory SHA-256 for 44.07.33.32:
- `libMediaAppLogic.so.1.0.0` — `6a6a19095602a1960e8f9acdda37f3da408d01acd531e0a87a879a40483019d2`
- `ExportController` — `75a393a89d79b8c7112a13d4cc3482d9088f8da23da95fe579569e75ce2106eb`

## Install, switch off, remove

```
sh 10_CarPlay_Cluster_Info/install.sh          # or: sh install-all.sh 10 12
sh 10_CarPlay_Cluster_Info/uninstall.sh
sh 10_CarPlay_Cluster_Info/check-clean.sh      # after removal and a reboot, read-only
```

State on the NAC: `sh /opt/nac-unchained/features/10-carplay-cluster-info/feature-apply.sh --status`.
To switch it off without removing it: create a file `DISABLED` in `/opt/nac-unchained/features/10-carplay-cluster-info/` and reboot.
A reboot is needed after installing or removing: the programs read the files at start.

It does not overlap with the other features: no other NAC UNCHAINED feature changes `libMediaAppLogic` or `ExportController`.
