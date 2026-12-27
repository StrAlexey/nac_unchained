# 11 — Wireless CarPlay track

Title, artist, album and cover of **wireless** CarPlay (feature 02) in the Music app and on the instrument cluster, as with a cable. When the session ends, the old track goes from both.

- **Firmware 44.06.44.22 only.** On any other the installer stops and changes nothing.
- **It needs feature 02** (wireless CarPlay). For the text and the cover on the instrument cluster it also needs feature 10.
- No stock file is changed.

## Settings

They are in `/opt/nac-unchained/features/11-cp-track/config` on the NAC. After a change run `sh /opt/nac-unchained/features/11-cp-track/feature-apply.sh` and reboot.

| Setting | Default | What it does |
|---|---|---|
| `TRACK` | `1` | the track of wireless CarPlay. `0`: off |
| `COVER` | `1` | the cover too. `0`: only the text, less traffic for the Wi-Fi chip |

`sh /opt/nac-unchained/features/11-cp-track/feature-apply.sh --status` shows what is on. The log is `/tmp/nacu11-track.log` (states only, no titles).

## How it works

A wireless session also has an iAP2 channel to the iPhone inside CarPlay itself. The stock receiver knows it, but never uses it over Wi-Fi.

1. `libnacu11trk.so` in the CarPlay service (`conn_DigitalIPodOut`) joins this channel to a terminal. It only passes bytes. In memory it also takes out the check in `libNmeCarPlay.so` that lets only a cable session send on this channel.
2. `track-run.sh` starts a second copy of the stock `/usr/bin/ipod-player` on that terminal, only while the iPhone answers there.
3. `libnacu11trkp.so`, loaded only into that copy, makes it ask for the track and the cover as over a cable, and introduces the NAC as a wireless CarPlay unit, without the power messages.
4. The media service finds the player by itself, like any other phone. The rest is stock.
5. When the session ends, the player gets an empty track first, so no old title stays on the screens.

Both libraries work only with the files of 44.06.44.22: the places in `libNmeCarPlay.so` and `ipod-player` are fixed. For another firmware they have to be found again. They are at the top of `src/nacu11trk.c` and `src/nacu11trkp.c`; `src/build.sh` builds both.

## What was tested

**In the car** (Peugeot 508, NAC Wave 4, 44.06.44.22, iPhone, 26 and 27 December 2026):

- title and cover in the Music app and on the instrument cluster, with feature 10 installed;
- the old track goes when CarPlay drops;
- the player starts again after a restart of the NAC.

That was with 02 of v1.6, and this code was a part of 02 then. The libraries are the same, only the file names in them differ.

**On a PC**, with the files of 44.06.44.22:

- this folder alone and with 02, 06 and 10 of v2.0: installed, booted, switched off, removed;
- `libnacu11trk.so` with the NAC's own receiver and a pretend iPhone: greeting, three packets of 65535 bytes, end of the session.

**Not tested yet:**

- this folder in a car, and together with v2.0 in a car;
- an iPhone on the cable after a wireless session;
- a longer drive.

**Known problem:** once the Music app stayed empty while the instrument cluster showed the right track. A restart of our player cured it. The cause is not known.
