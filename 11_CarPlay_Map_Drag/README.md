# 11 — CarPlay Map Drag

> **Port to firmware 44.06.44.22** (added to this feature). The same instruction sits at `0x5e970` on 44.06 (file size 1374060,
> factory SHA-256 `e436e7bce9973174b7040797957a845e30e312ae774404bb9ed87ea76e2d4b1a`); offsets and hashes below
> are the author's for 44.07. Never run on a car with 44.06. Independent of feature 13, which changes `0x5e978`.

Maps in CarPlay can be dragged and scrolled with one finger. Pinch-to-zoom still does not work: the factory touch-screen description declares a single finger for the iPhone. Installation and removal are described in the [main README](../README.md).

**Tested by hand on one car** (Peugeot 3008 GT 2021, firmware 44.07.33.32, iPhone with iOS 26): the map drags with a finger. The lag is about 300 ms (an estimate by eye, not measured), so it looks a little sluggish, but it is usable. Feature 03 on the same car works too, also together with 11.

## What it changes

One instruction:

| File | Place | Was → becomes | Meaning |
|---|---|---|---|
| `libCarPlayAL.so.1.0.0` | `0x5e978` | `mov r7, #4` → `#8` | the iPhone is told the touch screen is **high precision** (the factory value says low precision) |

## Why 8

`features` is a bit mask of display capabilities; the bits add up. The values below are from Apple's Accessory Interface Specification (an MFi document, not public; revisions R22 and R29 were checked):

| Value | Bit | Meaning |
|---|---|---|
| 2 | 1 | knob |
| 4 | 2 | low-precision touch (the NAC's factory value) |
| 8 | 3 | high-precision touch (the value after feature 11) |
| 16 | 4 | touchpad |

This matches what is seen on the car: with the factory 4 the map does not drag (while the track slider in iOS 26 does). Some third-party tables number the bits differently (1 = knob … 8 = touchpad); they contradict the specification.

**Not verified:**
- What the iPhone actually receives. In the firmware the value reaches the Cinemo parameter `CINEMO_CARPLAY_DISPLAY_FEATURES` unchanged; what Cinemo then sends to the phone was not captured.
- The `primaryInputDevice` value the NAC sends. It was not decoded and feature 11 does not change it.

## Latency

Apple's CarPlay documentation (WWDC 2016, "Developing CarPlay Systems, Part 1") asks for less than 140 ms from touch to screen update on a high-precision display. With low precision a touch operates the UI and a swipe does not follow the finger, which is what the factory firmware does. On the car the lag came out at about 300 ms, clearly above 140 ms. Perhaps that is why the factory firmware declares low precision, but that is only a guess. The map moves, but behind the finger. It is not dangerous. If the lag bothers you, switch the feature off (see below).

## Together with feature 03 (full screen)

Feature 03 changes three other places in the same `libCarPlayAL.so.1.0.0` (`0x514a0`, `0x958b0`, `0x96548`). Each feature checks and writes only its own place, so they work together, installed or removed in any order. On the bench: after 11 and 03 the file has both changes, after removing either one exactly the other's change remains, after removing both the file is factory again.

## How it works

Same as feature 03: every place is checked by file size and the md5 of 32 bytes around it; if any place is not the known one, the installer refuses before writing anything. Bytes are written to a copy next to the file, the copy is checked, then `mv` replaces the file. Only our own bytes are undone. An emergency copy of the whole file goes to `/opt/nac-unchained/backup/11-carplay-drag`. At every boot `nac-unchained.service` runs `feature-apply.sh` again, which writes nothing when everything is already in place.

## Before installing: keep a factory copy on your computer

```
mkdir -p ~/stock-backup
scp root@<NAC>:/usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0 ~/stock-backup/
shasum -a 256 ~/stock-backup/libCarPlayAL.so.1.0.0
```

Factory SHA-256 for 44.07.33.32: `d413022b0a324ac14c890c90892cc3ba246786a1d2e7e36a366f03d4d7c18377`. If feature 03 is already installed the hash is different; that is fine, its places are separate.

## Install, switch off, remove

```
sh 11_CarPlay_Map_Drag/install.sh              # or: sh install-all.sh 11
sh 11_CarPlay_Map_Drag/uninstall.sh
sh 11_CarPlay_Map_Drag/check-clean.sh          # after removal and a reboot, read-only
```

State on the NAC: `sh /opt/nac-unchained/features/11-carplay-drag/feature-apply.sh --status`.

To switch it off without removing it: `touch /opt/nac-unchained/features/11-carplay-drag/DISABLED`, then reboot. If CarPlay touch ever misbehaves, do that first; the NAC itself is not endangered by this feature.

A reboot is needed after installing or removing: the CarPlay service reads the library at start.
