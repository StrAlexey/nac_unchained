# What this fork changes

This file describes everything this fork has on top of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained) **v1.6** (commit `df0ece6`): what was done, why, how it works, and what is and is not proven.

- [At a glance](#at-a-glance)
- [What moved into upstream v1.6](#what-moved-into-upstream-v16)
- [Feature 11: CarPlay at 60 pictures per second](#feature-11-carplay-at-60-pictures-per-second)
- [Feature 05: works together with 11](#feature-05-works-together-with-11)
- [All installers: a dropped connection and a second run](#all-installers-a-dropped-connection-and-a-second-run)
- [Boot hook and service](#boot-hook-and-service)
- [Removal: factory file times and exit codes](#removal-factory-file-times-and-exit-codes)
- [Clearer messages](#clearer-messages)
- [What was checked, and what was not](#what-was-checked-and-what-was-not)
- [Updating a NAC](#updating-a-nac)
- [Every changed file](#every-changed-file)

## At a glance

| Change | Why |
|---|---|
| Feature 11: CarPlay asks for 60 pictures per second | the factory value is 30; upstream has this only for Android Auto |
| 05 knows its place in the CarPlay library also with the byte of 11 | without this the two features could not be installed together on 44.06.44.22 |
| Installers finish even if telnet or SSH drops, and only one runs at a time | a dropped link could stop an install half-way |
| The boot hook reports failures and keeps the newer half of its log | it always said "success", and emptied the log when it grew |
| Removal restores the factory file times; every `check-clean.sh` has a real exit code | so a program, not only a person, can tell that nothing is left |

Apart from 11, the features do in the car exactly what they do in upstream v1.6.

## What moved into upstream v1.6

Before v1.6 this fork had features 10, 11 and 12, based on pull request 10 by Ihar Khayitau (iharkh), with firmware 44.06.44.22 added. Version 1.6 brings the same things inside its own features, so **this fork dropped its copies and uses upstream's**. Two features must never patch the same byte.

| Was in this fork | Is now in upstream | Difference |
|---|---|---|
| 10 CarPlay Cluster Info | 10 Misc Stuff, `CARPLAY_TEXT` | one byte in `ExportController`. The three places in `libMediaAppLogic` are gone: the text reaches the cluster without them |
| 11 CarPlay Map Drag | 05 Speed And Touch, `CARPLAY_MAP_DRAG` | the same byte |
| 12 CarPlay Cover | 10 Misc Stuff, `CARPLAY_COVER` and `COVER_FRESH` | the same two bytes |
| 06 recognising `libiap.so` after 12 | 06, version 14 | upstream lists the checksums of the changed library; ours calculated them |

Upstream's 10 also has `AA_TRACK_TEXT`, which this fork never had: Android Auto track text on old clusters. It is **on** by default and makes the cluster name the source "USB". `AA_TRACK_TEXT=0` in its `config` gives "Android Auto" back.

**Old copies on a NAC are replaced automatically.** The installer of 10 removes the old 10 and 12 (upstream does this). The installer of 05 in this fork removes the old 11 in the same way: its own undo puts the factory byte back, then 05 writes its own.

## Feature 11: CarPlay at 60 pictures per second

Firmware **44.06.44.22 only**. One instruction in `/usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0`, at `0x5e978`: `mov r8, #30` → `mov r8, #60`.

**Why.** CarPlay asks the phone for at most 30 pictures per second, while the 49 Hz screen can show up to 49. Use it with feature 05: without `FULL_FRAME_RATE` the screen still shows only every second refresh.

**How it patches.** The way is the one of feature 03, because a wrong byte in a system library is the main danger here:

1. The place is recognised by the size of the file and the MD5 of the 32 bytes around it. If it is not the known one, the installer refuses before writing anything.
2. An emergency copy of the whole file goes to `/opt/nac-unchained/backup/11-carplay-60fps`.
3. The byte is written into a copy next to the file, the copy is checked, and `mv` swaps it in. The system never sees a half-written library.
4. Removal writes back only our own byte. Anything unknown at that place is left alone and reported.
5. At every boot the feature checks itself and writes nothing if everything is in place.

**Switch it off** without removing it: `CP_60FPS=0` in `/opt/nac-unchained/features/11-carplay-60fps/config`, or a file `DISABLED` in that folder; then run its `feature-apply.sh` and reboot.

This feature was number **13** in this fork until 24.12, while 11 and 12 were taken by the features of pull request 10. A unit that still has 13 is moved over by installing 11: the installer undoes 13 and takes its place (the switch in its `config` is not carried over). Removing 11 removes an old 13 too, and `uninstall-all.sh` lists it as 11. The number 12 is free. If upstream adds its own feature 11, this one will need another number.

## Feature 05: works together with 11

**Problem.** On 44.06.44.22 three features patch the same library: 03 (three places), 05 (`0x5e970`, the map) and 11 (`0x5e978`). 05 recognises its place by 32 bytes, and the byte of 11 lies inside them. With 11 installed first, upstream's 05 reports "not the known stock bytes" and does not make the map draggable. With 11 installed after it, 05 can no longer remove its own byte.

**Solution.** If the byte at `0x5e978` is exactly the one 11 writes, 05 compares with the MD5 of the same 32 bytes including that byte. Any other difference still makes the place unknown. `check-clean.sh` of 05 knows it too. The 32 bytes that 11 checks start after the byte of 05, so 11 needed no change for it.

03, 05 and 11 can now be installed and removed in any order.

## All installers: a dropped connection and a second run

New file `_framework/hold.sh`, used by every `install.sh` and `uninstall.sh`, and by `install-all.sh` and `uninstall-all.sh`.

**Dropped connection.** When telnet or SSH drops, the shell and everything it runs receive a hang-up signal, and writing to the lost terminal fails. An install could therefore stop in the middle. Now, from the first write on:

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

- **03, 05, 11:** when the shared library is byte for byte an emergency copy again, it also gets that copy's modification time. The three look at each other's emergency copies, because only the feature installed first has the factory file.
- **02, 04, 05, 06, 07, 08:** `check-clean.sh` ends with 1 when it found something (`LEFT` lines) and with 0 when the unit is clean. Before, it could end with 0 in both cases. The other features already did this.
- **05:** `check-clean.sh` no longer calls a missing `/dev/input` (a copy of the firmware, not a running unit) a leftover.
- **Framework:** its removal also deletes the temporary `*.new` files that an install killed in the middle can leave.

## Clearer messages

- **02, 08:** `--status` of a feature that is not installed no longer reports its missing files as a fault.
- **06:** the early step (`--early`) says "not installed" and stops if the feature is not there.
- **09:** `--selfcheck` says that the feature is not installed.
- **03:** the message about CarPlay full screen, and a comment in `config`, say that `AA_CFG=0` switches the side panels off too.

## What was checked, and what was not

Checked on a PC, with the scripts running under the unit's own shell on the real files of firmware **44.06.44.22**:

| Check | Result |
|---|---|
| Each feature alone: install, reboot, removal, `check-clean.sh` (three rounds) | 11 of 11 |
| 03, 05 and 11 in every order of install and removal (three rounds) | 18 of 18, the same library in the end, clean after removal |
| All together, in reverse, over v1.5, over v1.6, over the old state of this fork, and back to v1.6 (three rounds) | 6 of 6 |
| A script killed while writing | 8 of 8: the next boot is clean and so is the removal |
| Full disk, dropped connection, second run | the features refuse or finish, no half-written file |
| The bytes against upstream v1.6 | the same places and values, apart from 11 |

A bench was used too: the firmware's own system and interface start on a PC, with a pretend phone, pretend car data and a pretend camera. Features 01, 02, 03, 05–11 were installed there, and 15 steps were walked: media, climate, driving functions, phone, settings, menu, CarPlay with maps and music, rear camera, back to CarPlay. The same walk was done after removing everything.

- No crash, and the main interface process never restarted, in both walks.
- With the features CarPlay fills the screen and the phone is offered 60 pictures per second; after removal both are as from the factory (narrow, 30).
- Title, artist, album and cover reached the data prepared for the cluster. After removal the text did not.
- The boot service ends well; with a deliberately broken feature it reports the failure and the start goes on.

The checks above ran while feature 11 still had the number 13. After the renaming, on the emulated unit: 11 alone, 03, 05 and 11 in four orders, the move from 13 to 11, removing an old 13 without moving first, and 05, 10 and 11 installed over the old 10–13 in three orders: all ended with the factory files after removal. The bench was not run again.

**Not checked:**

- **No live unit.** This merged version has not run in a car. 11 has never run in any car.
- **Other firmware.** The scripts of this fork were run only on the files of 44.06.44.22. For 44.07.33.32, 44.07.05.22 and 44.02.16.52 the patches are upstream's, unchanged.
- A real iPhone, an Android Auto phone, a real instrument cluster, sound. On the bench the track text was handed over past the media player.
- A real loss of power while writing. Killing a script is not the same.

## Updating a NAC

Follow [Updating from an older version](README.md#updating-from-an-older-version): reinstall **every** feature you have from this folder. Your settings are kept.

Coming from an earlier state of this fork, with 10, 11 or 12 installed: install **05 and 10**. They remove the old features and take their place. With 13 (60 FPS) installed: install **11**, which takes its place. Your switches in the `config` of the old 10, 11 and 12 are not carried over.

## Every changed file

Compared with upstream v1.6:

| Files | Change |
|---|---|
| `11_CarPlay_60FPS/` | new feature |
| `_framework/hold.sh` | new: hang-up protection and the lock |
| `_framework/boot-apply.sh`, `_framework/nac-unchained.service` | exit code, log, `ExecStart=-` |
| `_framework/uninstall-framework.sh` | also deletes leftover `*.new` files |
| `install-all.sh`, `uninstall-all.sh` | hang-up protection, one lock for the whole run, a line with the result |
| `uninstall-all.sh` | also lists an old 13 as 11 |
| `install.sh`, `uninstall.sh` of 01–10 | hang-up protection and the lock; 05 also replaces an old 11 |
| `check-clean.sh` of 02, 04, 05, 06, 07, 08 | exit code; 05 also knows the byte of 11 and accepts a missing `/dev/input` |
| `payload/feature-apply.sh` of 02, 03, 05, 06, 08, 09 | see the sections above |
| `payload/config` of 03 | one comment line |
| `payload/payload.md5` of 08, 09 | new checksum of `feature-apply.sh` |
| `README.md`, `FORK_CHANGES.md` | documentation |
