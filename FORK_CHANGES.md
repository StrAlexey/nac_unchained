# Changes since the fork

Everything this fork changes compared with [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained) **v1.5** (commit `4c49529`): what was done, why, how it works, and what is and is not proven.

- [At a glance](#at-a-glance)
- [New features 10–13](#new-features-1013)
- [Feature 06: works together with 12](#feature-06-works-together-with-12)
- [All installers: a dropped connection and a second run](#all-installers-a-dropped-connection-and-a-second-run)
- [Boot hook and service](#boot-hook-and-service)
- [Removal: factory file times and exit codes](#removal-factory-file-times-and-exit-codes)
- [Clearer messages in 02, 03, 06, 08, 09](#clearer-messages-in-02-03-06-08-09)
- [Fixes after the review](#fixes-after-the-review)
- [What was checked, and what was not](#what-was-checked-and-what-was-not)
- [Upgrading from v1.5](#upgrading-from-v15)
- [Every changed file](#every-changed-file)

## At a glance

| Change | Why |
|---|---|
| Features 10, 11, 12: CarPlay track on the cluster, map drag, album cover | missing in the factory firmware; taken from pull request 10 and extended to firmware 44.06.44.22 |
| Feature 13: CarPlay asks for 60 pictures per second | the factory value is 30 |
| 06 recognises the `libiap.so` that 12 changes | otherwise installing 12 took the CarPlay manoeuvres away from the cluster |
| Installers finish even if telnet or SSH drops, and only one runs at a time | a dropped link could stop an install half-way |
| Boot hook reports failures and keeps the newer half of its log | it always said "success", and emptied the log when it grew |
| Removal restores the factory file times; `check-clean.sh` has a real exit code | so "nothing is left" can be checked by a program, not only by eye |

What features 01–09 do in the car is **not** changed. The changes there concern installing, removing, messages and, in 06, recognising one library.

## New features 10–13

10, 11 and 12 come from **pull request 10 by Ihar Khayitau**, written for 44.07.33.32. This fork:

- added the places for firmware **44.06.44.22**, found by static comparison (the same instructions sit at other offsets, in files of other sizes);
- rewrote install, uninstall, `check-clean.sh` and the boot step in the way features 03 and 05 do it, so that each is a feature of its own with its own number, `config`, `DISABLED` switch, `--status` and removal.

13 is new in this fork.

### How all four patch

The way is the one of feature 03, because a wrong byte in a system library is the main danger here:

1. The place is recognised by the **size of the file** and the **MD5 of the 32 bytes** around it. If a place is not the known one, the installer refuses before writing anything.
2. An emergency copy of the whole file goes to `/opt/nac-unchained/backup/<feature>`.
3. The bytes are written into a **copy next to the file**, the copy is checked, and `mv` swaps it in. The system never sees a half-written library.
4. Removal writes back only our own bytes. A place that is neither the factory code nor ours is left alone and reported.
5. At every boot the feature checks itself and writes nothing if everything is in place.

### 10: CarPlay track on the cluster

Title, album and artist of the CarPlay track on the instrument cluster. Four instructions in two files, all of them or none.

| File | 44.07.33.32 | 44.06.44.22 | Change | Meaning |
|---|---|---|---|---|
| `libMediaAppLogic.so.1.0.0` | `0x16063c` | `0x160288` | `beq` → `nop` | CarPlay is no longer skipped when media sources are exported |
| `libMediaAppLogic.so.1.0.0` | `0x129d14` | `0x129960` | `mov lr, #14` → `#12` | the export slot of Baidu Carlife is given to CarPlay |
| `libMediaAppLogic.so.1.0.0` | `0x129d6c` | `0x1299b8` | `bl` → `bl` | an Android Auto export adapter is created in that slot |
| `ExportController` | `0x18be8` | `0x18bec` | `mov r5, #9` → `#3` | CarPlay is exported as source 3, the iPod's |

**Why source 3:** in the log of a real unit the track leaves through the iPod adapter. While the cluster was told another source is active, it did not match the track to it.

**Side effects:** the cluster may title the music "iPod"; Baidu Carlife loses its export slot. More: [10_CarPlay_Cluster_Info/README.md](10_CarPlay_Cluster_Info/README.md).

### 11: CarPlay map drag

One instruction in `libCarPlayAL.so.1.0.0` (`0x5e978` on 44.07, `0x5e970` on 44.06): `mov r7, #4` → `#8`.

**Why:** the factory firmware tells the iPhone that the touch screen is low-precision, and maps then do not follow the finger. The value 8 declares it high-precision.

**Limits:** no pinch-to-zoom; on the car where it was tried the map followed the finger about 300 ms late. More: [11_CarPlay_Map_Drag/README.md](11_CarPlay_Map_Drag/README.md).

### 12: CarPlay album cover

Two independent bytes, each with its own switch in `config`:

| Switch | File | 44.07.33.32 | 44.06.44.22 | Byte | Problem it removes |
|---|---|---|---|---|---|
| `CLUSTER_COVER` | `ExportProtocol` | `0x4930` | `0x56c8` | `7c` → `2e` | an iPhone cover is a file without an extension, and the program gave up on it. Now it is converted like any other picture |
| `COVER_FRESH` | `libiap.so` | `0x8694` | `0x8694` | `00` → `01` | the cover file was named after the track number, always 0 for CarPlay, so the first cover of the session stayed. Now it is named after the transfer |

`tools/libiap_cover_proof.py` repeats the static check of the second place on a PC. The cover on the cluster needs 10 as well. More: [12_CarPlay_Cover/README.md](12_CarPlay_Cover/README.md).

### 13: CarPlay 60 FPS

Firmware **44.06.44.22 only**. One instruction in `libCarPlayAL.so.1.0.0` at `0x5e978`: `mov r8, #30` → `#60`.

**Why:** CarPlay asks the phone for at most 30 pictures per second. The 49 Hz screen can show up to 49. Use it with feature 05 (`FULL_FRAME_RATE`): without 05 the screen still shows only every second refresh.

### 03, 11 and 13 in one library

All three patch `libCarPlayAL.so.1.0.0`, but at different places. Each checks and writes only its own bytes, so the order does not matter. On 44.06 the places of 11 and 13 are 8 bytes apart, so the 32 bytes that 13 checks start after the instruction of 11.

## Feature 06: works together with 12

**Problem:** 06 puts CarPlay manoeuvres on the cluster only if it knows `libiap.so` by the MD5 of the whole file. 12 changes one byte of that file (`0x8694`), so the MD5 no longer matched and the manoeuvres disappeared.

**Solution (06, version 13):** if that byte is exactly the one 12 writes, the MD5 is calculated with the factory byte put back. Any other difference still makes the library unknown. The places that 06's own library uses (`0x12680`–`0x15f3c`) are far from this byte.

## All installers: a dropped connection and a second run

New file `_framework/hold.sh`, used by every `install.sh` and `uninstall.sh`, and by `install-all.sh` and `uninstall-all.sh`.

**Dropped connection.** When telnet or SSH drops, the shell and everything it runs receive a hang-up signal, and writing to the lost terminal fails. v1.5 could therefore stop in the middle. Now, from the first write on:

- the hang-up signal is ignored, so the script goes on to its end;
- on a terminal, the output goes to `/tmp/nacu-<NN>-install.log` or `/tmp/nacu-<NN>-uninstall.log` and is shown when the writing is over, before the reboot question;
- `install-all.sh` and `uninstall-all.sh` also leave one line with the result in `/tmp/nacu-install-all.log` or `/tmp/nacu-uninstall-all.log`.

That is why the output now appears at the end and not line by line. The logs are in RAM and disappear with a reboot.

**Second run.** A script that goes on after a drop could meet the same command typed again, and both use the same temporary files. The first run now holds `/tmp/nacu-scripts.lock`; a second one refuses and changes nothing. A lock left by a killed run is recognised (its process is gone) and taken over.

**Not covered:** output piped back over the link, and loss of power.

## Boot hook and service

`_framework/boot-apply.sh`, version 3:

- **Exit code.** It ends with 1 if a feature or the shared preload step failed; it used to end with 0 always. The other features still run after a failure.
- **Log.** When `/tmp/nac-unchained.log` grows over 128 KB, the newest 64 KB stay. Before, the whole log was emptied, together with the reason for a failure.

`_framework/nac-unchained.service`: `ExecStart=` became `ExecStart=-`. The minus tells systemd to ignore the exit code, so a failed feature does **not** make the service a failed one.

## Removal: factory file times and exit codes

- **03, 10, 11, 12, 13:** when a file is byte for byte the emergency copy again, it also gets the factory modification time back, as 05 already did. 03, 11 and 13 share a library, so they also look at each other's emergency copies: the first one installed has the factory file.
- **02, 04, 05, 06, 07, 08:** `check-clean.sh` ends with 1 when it found something (`LEFT` lines) and with 0 when the unit is clean. It could end with 0 in both cases before.

## Clearer messages in 02, 03, 06, 08, 09

- **02, 08:** `--status` of a feature that is not installed no longer reports its missing files as a fault.
- **06:** the early step (`--early`) says "not installed" and stops if the feature is not there.
- **09:** `--selfcheck` says that the feature is not installed.
- **03:** the message about CarPlay full screen, and a comment in `config`, now say that `AA_CFG=0` switches the side panels off too.
- `payload.md5` of 08 and 09 was updated for the changed `feature-apply.sh`.

## Fixes after the review

The review of all the changes above found three small problems, none of which stops the unit from starting:

1. **10 on a nearly full disk.** Room was checked for one copy of `libMediaAppLogic`, one place at a time. The running program keeps the old 4.4 MB file on the disk until the reboot, so the first place could be patched and then neither the next one nor the undo had room. Now the room for the whole job (about 15 MB on the first install) is checked **before the first write**; with less, nothing is patched.
2. **12 next to a 06 from v1.5.** The old 06 does not recognise the changed `libiap.so`. The installer of 12 now finds such a 06 and says that 06 must be installed again, before the reboot.
3. **README of 10** said that `/` is put back to read-only after writing. The scripts do not do that; it stays writable until the reboot. The text was corrected.

## What was checked, and what was not

Checked on a PC, on the real files of firmware **44.06.44.22**:

<!-- RESULTS -->

**Not checked:**

- **No live unit with 44.06.44.22.** Features 10–13 have never run in a car with this firmware, and 13 has never run in any car.
- **44.07.33.32:** 10–12 were tried by hand on one car (Peugeot 3008 GT 2021) before they came into this fork. The fork's version was not run on 44.07; only the place of 11 was compared with a real file.
- A real iPhone and a real instrument cluster together with this version.
- A real loss of power while writing. Killing a script is not the same.

## Upgrading from v1.5

Run `sh install-all.sh` from the new folder and pick the features you have together with the new ones. Your `config` files are kept.

**If you add only 12 and already have 06, install 06 again too** (`sh 06_AA_Proxy_Cluster_Map/install.sh`), before the reboot. Otherwise the CarPlay manoeuvres disappear from the cluster.

## Every changed file

| Files | Change |
|---|---|
| `10_CarPlay_Cluster_Info/`, `11_CarPlay_Map_Drag/`, `12_CarPlay_Cover/`, `13_CarPlay_60FPS/` | new features |
| `_framework/hold.sh` | new: hang-up protection and the lock |
| `_framework/boot-apply.sh`, `_framework/nac-unchained.service` | exit code, log, `ExecStart=-` |
| `install-all.sh`, `uninstall-all.sh` | hang-up protection, one lock for the whole run, a line with the result |
| `install.sh`, `uninstall.sh` of 01–09 | hang-up protection and the lock |
| `check-clean.sh` of 02, 04, 05, 06, 07, 08 | exit code |
| `payload/feature-apply.sh` of 02, 03, 06, 08, 09 | see the sections above |
| `payload/config` of 03 | one comment line |
| `payload/payload.md5` of 08, 09 | new checksum of `feature-apply.sh` |
| `README.md`, `FORK_CHANGES.md` | documentation |
