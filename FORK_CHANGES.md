# What this fork changes

This file describes everything this fork has on top of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained) **v2.0** (commit `1e07ce8`): what was done, why, how it works, and what is and is not proven.

- [At a glance](#at-a-glance)
- [The step to v2.0](#the-step-to-v20)
- [What moved into upstream v1.6](#what-moved-into-upstream-v16)
- [Dropped: the hotspot at the start, CarPlay at 60 pictures per second](#dropped-the-hotspot-at-the-start-carplay-at-60-pictures-per-second)
- [Feature 02: wireless CarPlay after a drop](#feature-02-wireless-carplay-after-a-drop)
- [Feature 06: settings for a Peugeot 508](#feature-06-settings-for-a-peugeot-508)
- [Feature 09: all 8 themes without telecoding](#feature-09-all-8-themes-without-telecoding)
- [All installers: the reboot](#all-installers-the-reboot)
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
| 02 restarts CarPlay only for the phone that lost its session, and keeps its log over a restart | a laptop in the hotspot or an unplugged adapter was enough for a restart |
| 02 keeps CarPlay for the device that has it; the others in the hotspot get the Wi-Fi only | the hotspot is also there for a laptop or a second phone |
| 02 shows the track and cover of wireless CarPlay in the Music app and on the instrument cluster (44.06.44.22) | without a cable the NAC never asked the iPhone for them |
| 02 opens CarPlay on the hotspot only once the iPhone is on Bluetooth | without the Bluetooth talk the NAC has no certificate for the iPhone, and CarPlay did not come up at the start |
| 02 lets CarPlay wait longer for a silent iPhone, and does not give up looking for it after a drop | a second line behind v2.0's cure for the freezes of the Wi-Fi chip |
| 02 leaves the hotspot alone while CarPlay runs, and brings it back also when the NAC returned as a client of a home network | less traffic on the same Wi-Fi chip; the hotspot stayed off after such a restart of the chip |
| 02 asks the iPhone for the maneuvers over the hotspot too, and 06 shows them (44.06.44.22) | without a cable the NAC never asked for them |
| 06 can show the iPhone's map from farther away, the car marker in the middle with every navigator (`FORK-508-WIDE`) | the map was cut close, and each navigator put the marker elsewhere |
| 06 has two more settings for a Peugeot 508, also for Waze | from before v2.0, for those whose picture v2.0's own `CIROCCO-508` does not suit |
| 09 shows all 8 themes in the menu (44.06.44.22) | most cars have 1 to 3 themes coded, so the new ones were not in the menu |
| Installers finish even if telnet or SSH drops, and only one runs at a time | a dropped link could stop an install half-way |
| The boot hook reports failures and keeps the newer half of its log | it always said "success", and emptied the log when it grew |
| Removal restores the factory file times; every `check-clean.sh` has a real exit code | so a program, not only a person, can tell that nothing is left |

Apart from these changes in 02, 06 and 09, the features do in the car exactly what they do in upstream.

## The step to v2.0

The base is v2.0, with all its features as they are. The changes of this fork were put on top of its scripts again, one by one.

| Part | v2.0 | This fork on top |
|---|---|---|
| Freezes of the Wi-Fi chip | `nacu02-bus` ends them after about 0.1 seconds | taken over as it is. Our longer wait stays as a second line |
| Bluetooth during wireless CarPlay | the watcher leaves it alone, the NAC switches it off by itself | the same: our own switching and asking again (watcher versions 5 to 13) is gone |
| CarPlay before Bluetooth at the start | not covered | our wait stays (`CP_BT_FIRST`) |
| After a drop | 3 restarts, for any device in the hotspot | our way back stays: only for the phone of the session, and it goes on |
| Peugeot 508 | `CIROCCO-508`, calculated from photos | our two stay under other names: `FORK-508-MARKER-UP`, `FORK-508-WAZE`; new is `FORK-508-WIDE` |
| Track, one device, kept log, all 8 themes, `hold.sh`, boot hook | not there | ours, unchanged |

**What `nacu02-bus` does.** It watches the controller of the Wi-Fi chip (`02190000`) through `/dev/mem`. When a transfer stands still, it writes one value into one register (Force Event, data timeout). The stock driver then sees an ordinary timeout and repeats the transfer. We read this from the program itself: it has a single write, and no address of the eMMC controller. It works below the interface of the NAC, so `WIFI_BUS=0` is there for those who do not want that. It has not run in our car yet.

**How the files are packed.** `pack.bin` of each feature is upstream's, byte for byte. Files of `bin/` and `payload/` that this fork changed or added are in `pack-fork.bin` next to it. `_framework/open.sh` opens both and lays ours on top. The key of ours comes from the content of `pack.bin`, so it opens on the same firmware versions and only together with the `pack.bin` it was made for. Without `pack.bin` in the folder, `bin/` and `payload/` are used as they lie there.

**A bug found on the way.** `hold.sh` replaced the clean-up of the opened files, so they would have stayed in the RAM until the next reboot (19 MB with 09). `hold.sh` now cleans them up.

**Mistakes of our merge, found in a second check on 27.12 and corrected.**
- **02:** the CarPlay watcher looked every 5 seconds only. Its quick looks (every second while it waits for Bluetooth at the start, every 2 seconds after a drop) were there, but no longer called. CarPlay came back later than before the merge.
- **06:** `install.sh` run alone (and `base=3`) numbered the bases differently from `install-all.sh`: 3 was the Peugeot 3008 there, not the 508. `install-all.sh` itself was right. Our two bases are now called `FORK-508-...` and come last in both lists.
- **Removers:** a feature whose installation had been cut could stop being removed at a dropped connection, and its errors were not shown. `open.sh` now leaves the traps to `hold.sh`.
- **`install-all.sh`, `uninstall-all.sh`:** their reboot at the end now has the bus address too, so it works over SSH.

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

## Dropped: the hotspot at the start, CarPlay at 60 pictures per second

This fork has no features 11, 12 and 13 any more. Until 26.12.2026 it had two of its own under these numbers.

| Was | Why it is gone |
|---|---|
| **The hotspot at the start** (12, for some hours 11): switched the NAC's hotspot on after every start | the NAC remembers a hotspot that was switched on in its menu, and brings it up by itself after a start. In the menu the switch alone starts nothing: after it, OK has to be pressed twice |
| **CarPlay at 60 pictures per second** (13, then 11): asked the iPhone for 60 instead of 30 | no gain was ever measured. Upstream's author writes that CarPlay does not give more than 30, about 25 in his tests. Feature 06 tells the iPhone 25 for the main screen anyway (`CARPLAY_MAIN_FPS`), which overrides the 60 |

**A NAC that still has them:** `sh uninstall-all.sh 11 12 13` removes what is there of them. The folders are not in this copy, so each is undone by the script it brought along: the service of the hotspot goes, the CarPlay library gets its factory byte back. If a feature cannot be undone it stays, marked `DISABLED`, and the next start tries again. After that switch the hotspot on in the NAC's menu once. 05 keeps knowing its own place in the CarPlay library with the byte of the 60 too, so the two can be removed in any order.

## Feature 02: wireless CarPlay after a drop

The watcher for CarPlay (`wireless-cp-run.sh`, version 14) restarts the CarPlay service when a session has dropped and does not come back. It did so too often, and its log was lost with every restart of the NAC. Now:

- A session over the cable (an iPhone or a wireless adapter in the USB socket) is not counted. Before, unplugging an adapter with a laptop in the hotspot led to three restarts of the CarPlay service.
- A phone that went from the hotspot to the cable is looked for again when the cable is out, if it is still in the hotspot.
- An iPhone or an adapter plugged into the USB port has `CP_USB_WAIT` (45) seconds to start CarPlay over the cable, and nothing is restarted in that time (version 9). Before, a drop on the hotspot counted on until the session over the cable ran, so the restart could cut it off as it started. The same holds for the restart at the start of the hotspot.
- After a drop it restarts the service only if the phone that had the session is still in the hotspot, or an iPhone talks to the NAC over Bluetooth. Before, any device in the hotspot was enough.
- The way back after a drop is shorter (version 10). In the car the iPhone never came back by itself, but 5–16 seconds after each restart made while it talked to the NAC over Bluetooth. From the cable to the hotspot it took 62 seconds: the first restart came before the iPhone was on Bluetooth, the second one waited 30 seconds after the first. Now a restart is allowed 10 seconds after the one before if the iPhone came back on Bluetooth in between, `CP_BT_GRACE` is 3 seconds instead of 10, once the iPhone is on Bluetooth only that wait counts, and the watcher looks every 2 seconds after a drop.
- The log also notes, once a minute, when the Wi-Fi chip stood still.
- The logs of both watchers are copied to `/var/temp/nacu02-wireless.log`, which survives a restart. The log of the start before is `nacu02-wireless.log.1`. `CP_KEEP_LOG=0` in the `config` switches the copy off. Removing 02 deletes both files. Up to version 9 the copy was never written on a NAC: the watcher used `cksum`, which the NAC does not have.

**What the drops are.** In the car (26.12) the kernel log shows the Wi-Fi chip standing still for 10 seconds at a time. Sessions often ended meanwhile. Since v2.0 `nacu02-bus` is there to end them. Besides, 02 puts less on the chip, waits longer (next section) and brings CarPlay back sooner.

### A longer wait for a silent iPhone (`libnacu02ka.so`)

- **What the NAC does.** Its CarPlay service asks a silent iPhone after 1 second and then every 3 seconds, and ends the session after 3 questions without an answer: 9 to 12 seconds. A pause of the chip lasts 10 seconds, so it was a matter of luck. In three recorded pauses the screen left CarPlay before the chip was back, so the NAC had given up, not the iPhone.
- **What changes.** 6 questions instead of 3: 18 to 21 seconds. The picture stands still during the pause and may go on after it.
- **How.** A small library in the CarPlay service changes this one number on its way to the system. Nothing in the NAC's files or in its code in memory is patched. Any other setting passes unchanged.
- **The price.** An iPhone that really left is noticed about 9 seconds later. A pause longer than about 18 seconds still ends the session, and so does an iPhone that gives up by itself.
- `/tmp/nacu02-cplink.log` notes who ended each session: the NAC, the iPhone, or no answer for too long. It goes into the kept log too.
- `CP_STALL_WAIT=0` in the `config`, then `feature-apply.sh` and a reboot: as the factory has it.

### The way back after a drop (watcher version 12)

- **It does not give up any more.** After 3 restarts without a session the watcher left CarPlay alone for good, even if the iPhone came back later. Now it goes on with one restart every 60 seconds, 10 at most, while the phone is there (`CP_SLOW`, `CP_SLOW_MAX`). An iPhone that comes back on Bluetooth starts the quick restarts afresh. `CP_SLOW=0`: as before.
- **Less for the chip in the worst moment.** After a drop its state is asked at most every 10 seconds, not at every look.
- **The mark of an Android Auto phone** is taken away while CarPlay has the hotspot (`wireless-aa-run.sh`, version 15). In version 14 the mark of a phone that had left could stay and hold up the restart that brings CarPlay back.

### Bluetooth first at the start (watcher version 13)

- In the car CarPlay did not come up by itself on two starts in a row (27.12). The NAC gets its certificate for CarPlay over the Bluetooth talk with the iPhone. The iPhone opened CarPlay over the hotspot 5 and 19 seconds before that talk was there, the NAC gave an empty certificate, and the session ended. After that the iPhone sent nothing to the CarPlay port, however often the service was restarted, until its Bluetooth was switched off and on. On the start that worked, Bluetooth was there first.
- When the hotspot comes up, the four firewall rules for CarPlay are now added only once the Bluetooth talk is there. Until then the iPhone does not see the NAC's CarPlay on the Wi-Fi. After 90 seconds they are added in any case. `CP_BT_FIRST` in the `config` sets the time, `CP_BT_FIRST=0` is as before.
- `mdnsd` is still restarted as the hotspot comes up, before the rules. A first try restarted it together with them, just as the iPhone came, and CarPlay took 124 seconds. If no session comes, it is restarted once more 15 seconds after the rules, not 60.
- It is only for the start of the hotspot. A drop later is handled as before.

### Several devices in the hotspot (watcher version 10)

- **CarPlay stays with the device that has it.** While a session runs over the cable (an iPhone or an adapter), no phone in the hotspot gets to the CarPlay receiver. While a phone has a wireless session, only that phone does. The others keep the Wi-Fi.
- **Its place is kept for 60 seconds after a drop** (`CP_HOLD`), also if the phone comes back with another address. Then any phone may take CarPlay.
- It is one firewall rule of ours for new connections to port 7000 on the hotspot. It goes when the session is over, the hotspot is off, the watcher stops or 02 is removed. `CP_OWNER=0` in the `config` switches this off.

### The track and cover without a cable (watcher version 11)

Over a cable the NAC's `ipod-player` asks the iPhone for title, artist, album and cover. In a wireless session that talk ends together with Bluetooth, so the Music app and the instrument cluster stayed empty. The iPhone offers the same talk inside the wireless CarPlay session, but the factory programs do not use it.

- `libnacu02trk.so` in the CarPlay service joins that channel to a terminal. It first greets the iPhone; nothing else happens until the iPhone answers.
- `track-run.sh` then starts a second copy of the factory `ipod-player` on the terminal, with `libnacu02trkp.so` for that copy only. The media service finds it like any phone. The CarPlay watcher starts and stops the script.
- When the session drops, an empty track is sent first, so no old title stays on the screens.
- The watcher does not take this player for an iPhone on the cable.
- `CP_TRACK=0` in the `config` switches it off, `CP_TRACK_COVER=0` leaves out the cover only.
- No factory file is changed. It works with the CarPlay library and `ipod-player` of 44.06.44.22 only (compared by checksum); on other firmware it stays off and the rest of 02 works as before.
- The logs hold states only, no titles.

### The maneuvers without a cable (from 28.12)

- `libnacu02cpturns.so` is feature 06's own library for the cable (`libnacu06cpturns.so`) with other file names, so a refusal over the hotspot leaves the cable alone. `track-run.sh` version 2 loads it into the same second `ipod-player`, only when feature 06 has its maneuvers on.
- `libnacu02trkp.so` adds the maneuvers to what the player tells the iPhone it takes. If the iPhone refuses, the next try is without them, and the track stays.
- It also writes down which app navigates and whether it has a route (`/tmp/nacu02-nav`). Waze gives its name but no maneuvers, so its route is reported to the map program as a route without maneuvers.
- `CP_TURNS=0` in the `config` switches it off.

### Less traffic, and the hotspot back (from `wireless-aa-run.sh` version 14)

- While CarPlay runs or its place is kept, the hotspot is not asked for its devices every 2 seconds, and no phone in it is asked for Android Auto. The CarPlay watcher asks the chip for its state once a minute instead of every 5 seconds.
- The NAC restarts its Wi-Fi chip by itself when it hangs. If it then came back as a client of a home network, 02 left the hotspot off. Now it switches the client off and the hotspot on again. `AP_RETURN_CLIENT=0`: as before.

## Feature 06: settings for a Peugeot 508

Two bases from before v2.0, offered by `install-all.sh` as answers 7 and 8, and a new one, 9 (below). Try `CIROCCO-508` of v2.0 first. They are in the form of the settings before v2.0, which 06 still reads:

| Base | Android Auto | CarPlay |
|---|---|---|
| `FORK-508-MARKER-UP` | `inset_bottom=60`, an owner's number for Google Maps | an owner's `CARPLAY_PICTURE`: Apple Maps in the middle |
| `FORK-508-WAZE` | `inset_bottom=100`, an owner's number for Waze | the same line with `sw=680` instead of 800 |

The numbers come from issues 28 and 62 of the upstream project. **`sw=680` is an estimate of this fork.** Waze moves the car marker to the right while it navigates, on the phone too. A narrower seen part should move it about 60 columns back to the left, if Waze respects it. The other bases are unchanged.

**`FORK-508-WIDE` (28.12)** is `CIROCCO-508` with other lines for the iPhone.

- The iPhone is asked for 1280×592. `nacu06-view` stands between the decoder and the display program, which takes 800×480 at most. It cuts 1024 columns out, makes them 800, and moves the picture so that the marker comes to one place. With less map to the left of the marker it takes fewer columns. A picture of up to 800×480, so also Android Auto, goes through it without a copy. With the other bases it is not started.
- Why the marker moved, read in the program code of iOS 26.1 (`CPSInstrumentClusterCardLayout`): if the room the insets leave is wider than 660 × 0.153 / (mm per point), iOS keeps a column for the card of the next turn at the left, also when no card is drawn. Here that is 659 points; the room was 880. The formula gives 776 with a route, we measured 775 to 778 with Waze, Google Maps and Yandex Navigator.
- So `CARPLAY_PICTURE` leaves a strip of 16×340 in the middle. It is too narrow for the column and not high enough (383) for a card above. Every navigator should put the marker there, with a route and without. The idea is from `robertnisipeanu/idrive-apps` (pull request 354, BMW).
- `carplay-view` has one line for every app. No name and no colour is needed. With a line for each app the marker could leave the picture when the name was wrong.
- An app can still have a line of its own. Only then `feature-apply.sh` puts `libnacu06cpname.so` into `ipod-player`, before the library of the maneuvers. It only reads along and writes down the app of the route (0x5201, parameter 19). Over the hotspot `libnacu02trkp.so` does it. The last name is kept in `carplay-view.last`.
- An update over an earlier `FORK-508-WIDE` brings its `CARPLAY_PICTURE` line up to date, because it belongs to the new `carplay-view`. A line of your own stays.
- `nacu06-view` reads the view (full, small, pop-up) from the log of the display program, and the app and its route from `/tmp/nacu02-nav`.
- It only reads the decoder's file and writes one of its own in the RAM.

The README of 06 is that of v2.0 with these lines and a paragraph about wireless adapters.

## Feature 09: all 8 themes without telecoding

**Why.** The menu lists only the themes coded in the car, in the 8 values `MENU_AMBIANCE_1` to `MENU_AMBIANCE_8`. Themes 7 and 8 of this feature were installed but not in the menu.

**How it works.** The list is made by `AmbianceManager::loadNormalAmbiences` in `libHMIMasterLib.so.1.0.0`. The new `allthemes.sh` makes a copy of that library in the feature's folder and changes two instructions in it:

| Place | Factory | In the copy |
|---|---|---|
| `0x4f4d8` | a value that cannot be read: leave the theme out | go on |
| `0x4f650` | take the theme only when its value is 1 | always take it |

**The instrument cluster.** It tells the NAC which themes it has coded. The factory settings library compares this with the menu's list, and if the cluster lacks even one of the themes, it hides the whole entry. That happened in a Peugeot 508 whose cluster has only themes 1 and 2. So `libSettingsAppLogic.so.1.0.0` gets a copy too:

| Place | Factory | In the copy |
|---|---|---|
| `0x13e08` | a theme the cluster lacks: hide the entry | show it |
| `0x129dc`, `0x12a74` | a theme the cluster lacks: set the default theme | set the chosen theme in the NAC and send the cluster the first theme it has (mostly 1) |
| `0x126ac` | at the start the NAC takes the cluster's theme when they differ | not when the cluster lacks the NAC's theme |

So with a theme the cluster lacks, the two screens show different themes. With a theme it has, both change as before.

At boot both copies are laid over the factory libraries, both or neither, like the other files of 09. The factory files and the car's coding are never written. The copies are used only if their checksums are right and they were made from the libraries this NAC has. The boot guard of 09 covers it too: after 3 starts that were not confirmed, 09 switches itself off.

Only firmware **44.06.44.22** is supported. With the others 09 works as before and shows the coded themes. **Switch it off:** `ALL_THEMES=0` in the new `config` of 09.

## All installers: the reboot

The NAC's `reboot` asks over the system bus. A session over SSH does not have the address of that bus, so the reboot failed: "Failed to connect to dbus". All installers and removers now give it the address (`/run/dbus/system_bus_socket`). An installer also says so when the NAC does not take the reboot.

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

- **03, 05** (and the dropped 11): when the shared library is byte for byte an emergency copy again, it also gets that copy's modification time. The three look at each other's emergency copies, because only the feature installed first has the factory file.
- **02, 04, 05, 06, 07, 08:** `check-clean.sh` ends with 1 when it found something (`LEFT` lines) and with 0 when the unit is clean. Before, it could end with 0 in both cases. The other features already did this.
- **05:** `check-clean.sh` no longer calls a missing `/dev/input` (a copy of the firmware, not a running unit) a leftover.
- **Framework:** its removal also deletes the temporary `*.new` files that an install killed in the middle can leave.

## Clearer messages

- **02, 08:** `--status` of a feature that is not installed no longer reports its missing files as a fault.
- **06:** the early step (`--early`) says "not installed" and stops if the feature is not there.
- **09:** `--selfcheck` says that the feature is not installed.
- **03:** the message about CarPlay full screen, and a comment in `config`, say that `AA_CFG=0` switches the side panels off too.

## What was checked, and what was not

**Numbers in the tables below:** "11" (before 24.12: 13) is the dropped CarPlay at 60 pictures per second, "12" the dropped hotspot at the start. Neither is part of this fork any more; the checks of 11, 12 and 13 are kept as a record.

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
- With the features CarPlay fills the screen; after removal it is as from the factory (narrow).
- Title, artist, album and cover reached the data prepared for the cluster. After removal the text did not.
- The boot service ends well; with a deliberately broken feature it reports the failure and the start goes on.

On the emulated unit, 24.12: 11 alone, 03, 05 and 11 in four orders, the move from 13 to 11, removing an old 13 without moving first, and 05, 10 and 11 installed over the old 10–13 in three orders: all ended with the factory files after removal. The bench was not run again.

The changes in 02, 06 and 09 and feature 12 (24.–25.12):

| Check | Result |
|---|---|
| Emulated unit: every feature installed, run again, removed; all together in both orders | all 68 checks passed, factory files after removal |
| The hotspot at the start, while it was a part of 02: 29 cases with a stand-in for the Wi-Fi manager (normal start, client on, Wi-Fi off, hotspot already on, switched off by hand later, switches at 0, manager not ready or deaf, client that stays on, watcher restarted) | the hotspot comes on once where it should and is left alone otherwise |
| Feature 12 (25.12): 23 of those cases with its own script | the same results as in 02; the hotspot and the client were never on together |
| 12 alone (install, boot hook, a damaged unit, switched off and on, removal, also of a damaged installation), 02 alone, all features in both orders, over the state with the hotspot in 02 and over the old 10–13 | passed, factory files after removal |
| 06: answers 1, 3 and 4 | the right base becomes the `config` |
| 02, wireless CarPlay after a drop: 11 cases with stand-ins for the NAC's services (the phone stays, only a laptop is left, the phone returns later, an adapter is unplugged, from wireless to the cable, Bluetooth refused or switched off late, the kept log), old and new version side by side | restarts only for the phone of the session, Bluetooth is on again after it, no address in the log |
| 02, watcher version 10 (26.12): 14 cases with stand-ins in two shells (a second phone during a session and after a drop, another address, an adapter, wireless to cable and back, a rule left behind, the hotspot going down, Bluetooth off by the NAC or by the user, the settings at 0) | the rule is there exactly while it should be, restarts as intended |
| 02, `wireless-aa-run.sh` version 14 (26.12): the chip restarted with the client on, with it off, with a client that stays on; CarPlay during the watch | the hotspot is back, never together with the client; nothing is asked while CarPlay runs |
| 02 in the car (Peugeot 508, 44.06.44.22, 26.12): both watchers replaced during a wireless session | the session went on, the rule for the phone is in place, the log is copied to `/var/temp` |
| 02, the track without a cable (26.12): both libraries with a pretend iPhone (greeting, link, three packets of 65535 bytes, end of the session, without the switch file); 02 installed, `CP_TRACK=0`, a foreign `ipod-player`, removed | every byte arrives, the old title is cleared, nothing is sent without the watcher; the emulated unit is as before after removal |
| 02 with the track, on the emulated unit (26.12): 01–03 and 05–12 together in both orders, over the 02 of the state before, 02 alone; the boot hook run again; removed | everything installs, a repeated boot changes nothing, the libraries of 02 and 06 share the preload list of the CarPlay service, factory files after removal |
| The same in the car (Peugeot 508, 44.06.44.22, with 10 installed, 26.12) | title and cover on the cluster and in the Music app, confirmed by the owner. A first version started several players at once (`grep -x` does not work in the NAC's shell); the NAC showed device errors and the Music app stood still until the player was started again. Corrected |
| 02, the longer wait (26.12): the NAC's own CarPlay library with and without `libnacu02ka.so` on a PC, 12 connections each, all packets lost for a time | 10 seconds: 12 of 12 ended without it, none with it; 15 seconds: none with it; 24 seconds: all, after about 19. Other settings pass unchanged. The log tells the four ends of a session apart |
| 02, watcher version 12 and `wireless-aa-run.sh` version 15 (26.12): 9 cases with stand-ins, partly side by side with the version before | the restart after a drop comes 7 seconds after it instead of 12, with 2 questions to the chip instead of 9; after 3 failed restarts it goes on, before it stopped for good; the mark of an Android Auto phone goes when CarPlay runs |
| 02 with both, on the emulated unit (26.12): all features together in both orders, over the 02 of the state before, 02 alone; `CP_STALL_WAIT=0` and back; installed twice; removed | everything installs, a repeated boot changes nothing, the three libraries of 02 and the one of 06 share the preload list of the CarPlay service, factory files after removal |
| 02, watcher version 13 (27.12): 6 cases with stand-ins (Bluetooth 20 seconds after the hotspot, no iPhone on Bluetooth, the watcher started again during a session, the hotspot on again, an iPhone on the cable meanwhile, `CP_BT_FIRST=0`) | CarPlay opens with the Bluetooth talk or at the limit; a session over the cable is not touched |
| The same in the car (Peugeot 508, 44.06.44.22, `BT_OFF=0`, 27.12): one start each | version 12: no CarPlay by itself on two starts. Restart of `mdnsd` together with the rules: after 124 seconds. Version 13 as it is now: after 68 seconds, with the map on the cluster |
| The hotspot as 11 and 60 pictures per second gone (26.12): all features in both orders; over the state before with both old features; the old 12 switched off with a setting of its own; the old 11, 12 or 13 alone; an old one that cannot be undone. Emulated unit | the old features go, the setting is kept, the byte is 30 again, a repeated boot changes nothing, factory files after removal (over the first version of 13 only the time of one library differs); if the undo fails, nothing is installed |
| The full round again after these changes: every feature alone, 03, 05 and 11 in 18 orders, all together over v1.5, v1.6 and two older states of this fork and back to v1.6, 8 kills while writing, full disk, dropped connection, second run | passed; going back to v1.6 leaves one line in v1.6's own `check-clean.sh`, on the emulated unit also with v1.6 alone |
| After the merge of upstream `bee584f` (03 version 3.17, 06 version 15): 03, 05, 06 and 11 alone, 3 mixed orders of 03, 05 and 11, all features together, over v1.5, v1.6 and the state before the merge, back to v1.6, `CARPLAY_WIDTH` 1920 and 1912 back and forth | passed, with the same line in v1.6's own `check-clean.sh` |
| After the merge of upstream `243e08b` (03 version 3.18, 06 version 16): 03 and 06 alone, one mixed order of 03, 05 and 11, all features together, over v1.6 and over the state before the merge; upstream's `CARPLAY_BWB_OFF` on, off and removed together with 02; the two 508 settings of 06; a line in the config of 06 that cannot be used | everything installs, survives a repeated boot and removes to the stock files. 02's and 03's libraries share the preload list of the CarPlay service. A bad line is named, the other settings stay. Emulated unit only, not tested in the car |
| The step to v2.0 (27.12): every feature alone from the packed folder (installed, installed again, removed), all but 04 together, over the state of this fork before and over v2.0 itself; `pack-fork.bin` damaged in 6 places and one of another feature; watcher version 14 beside version 13 in 6 cases. Under the unit's own shell and `openssl` | the packed and the unpacked files install the same, settings are kept, a damaged or foreign pack is refused before anything is written, nothing is left in `/tmp`, factory files after removal; the watcher makes the same restarts and leaves Bluetooth alone |
| Second check of the step to v2.0 (27.12): every difference from v2.0 read twice; the watcher in real time, side by side with the version before; the state of our car (its settings, `BT_OFF=0`, leftovers) taken to v2.0, started twice, taken back, and removed; the same features of plain v2.0 next to it | see the mistakes above; after the corrections the watcher looks and restarts at the same seconds as before the merge |
| 02, the maneuvers without a cable (28.12): a pretend iPhone with the messages recorded in the car (Waze twice, then Google Maps), a drop, an iPhone that refuses. PC | a route is reported and ended each time; after a refusal the track goes on without the maneuvers |
| The same in the car (Peugeot 508, 44.06.44.22, 28.12) | the owner saw the maneuvers, the distance, the track and the cover over the hotspot, with Google Maps |
| 06, `nacu06-view` (28.12): a pretend decoder with the marker at the places of every app, with a route, after one and without one, on the full, the small and the pop-up map; a dead player, broken numbers, a file cut short, stopped and started again. PC, with the memory checks of the compiler | the marker comes to one place (Yandex Navigator without a route 12 of 800 columns to the left); no torn pictures; the old numbers stay when the new ones are broken |
| 06, a drive again (28.12): the messages of the iPhone and 45 pictures recorded in the car behind an adapter, in their order, through `nacu06-view`. PC | the marker in the middle with Waze, Yandex Navigator, Apple Maps and Google Maps, with a route and without; not with Yandex Navigator opened after Waze without a route |
| 06, `libnacu06cpname.so` (28.12): the NAC's own `ipod-player` in the emulator with both libraries and a pretend iPhone, on the Bluetooth line. PC | names, starts and ends of the routes are written down; the maneuvers work as before |
| 06, the strip (28.12): the formula of iOS against 6 measurements, 4 of ours and 2 of the BMW project; the NAC's own CarPlay library in the emulator, asked by a recorded iPhone; the marker at rows 300 to 541 in all three views. PC | within 4 points; the iPhone is told of 16×340; the marker is in the middle and in sight each time |
| 06, the pictures of the four navigators from the car through the program for the NAC (28.12), emulated | the same colours, 42 to 50 dB against an exact calculation |
| 02 and 06 in the files of 44.06.44.22 under the NAC's own shell (28.12): `CIROCCO-508`, `FORK-508-WIDE`, again with changed numbers, back, removed | back is the same `config` byte for byte; nothing is left after removal |
| 11 to 13 gone (26.12): `uninstall-all.sh` with no folder for them, over the state before with both (the hotspot switched off, and with all other features), over the hotspot as 11, both alone, through the dialog, an old one that cannot be undone, numbers that are not installed. Emulated unit | the old ones go by their own undo, the byte is 30 again, the others stay, a repeated boot changes nothing, factory files after removal; one that cannot be undone stays, is reported, and the exit code is 1 |
| 09: switch off and on, reinstall, a damaged copy | the copy is removed, made again or repaired as expected; 4 bytes differ from the factory library |
| 09 on the bench, a car with only themes 1 and 2 coded | the running interface gives the menu 8 themes; with the old version 2 |
| 09 on the car's NAC: the functions of the changed settings library, run apart from the interface with 5 sets of cluster themes | a theme the cluster has goes to both, any other to the NAC only; the cluster gets its first theme |
| 09 in the car (Peugeot 508, 44.06.44.22, cluster with themes 1 and 2) | the entry is back and the themes change |
| The 15-step walk on the bench with all features | no crash, the main interface process never restarted. The settings screen does not open on the bench, with the old version either, so the theme list was read from the interface's memory, not seen on the screen |

**Not checked:**

- **09 ran in one car** (Peugeot 508, NAC 44.06.44.22, 24.12.2026): the owner confirmed the themes on the screen.
- **The hotspot after a start:** that the NAC brings it up by itself is the owner's observation in one car (Peugeot 508, 44.06.44.22). It has not been recorded in a log yet.
- **02 in the car.** A second iPhone in the hotspot and the return of the hotspot after a restart of the chip have not been seen in a car yet. The shorter way back after a drop was seen three times: 18 seconds after a drop of its own, 12 and 18 seconds after restarts of the CarPlay service made for a test (24 and 62 seconds with version 9). Whether the chip stands still less often with less traffic is not known: it also ran for 9 minutes without a pause with the old version. Why the NAC refuses to switch Bluetooth off is not known.
- **Drops go on.** In the car (27.12) the Wi-Fi chip still stood still for about 10 seconds every few minutes, with the cluster map and without it. When it came back, the iPhone had mostly ended the session itself, so the longer wait of the NAC did not save it. That was before `nacu02-bus`.
- **Bluetooth.** In the car (27.12, watcher version 11) the NAC's Bluetooth did not connect to the iPhone again after our watcher had switched it off and on a few times; only a restart of the NAC helped. Version 13 was then tried with `BT_OFF=0` only, which is what version 14 always does.
- **The step to v2.0 has not been in a car.** Not `nacu02-bus` either.
- **Watcher version 13 has one good start behind it**, in one car. The cases of the versions before it were not run again.
- **The track without a cable** has not been tried after a restart of the NAC, together with an iPhone on the cable, or without feature 10. The Wi-Fi chip stood still with it and without it; whether covers make that more frequent has not been measured over a longer drive.
- **The strip of `FORK-508-WIDE` has not run in a car.** Not known: whether Yandex Navigator keeps to it, how far away Apple Maps draws a route, and how much the heights differ. The version before it (a wide room, the marker found by its colour) did run on 28.12; Google Maps with a route stood to the right.
- **The other new bases of 06 have not run in a car.** The 508 numbers are owners' reports, and `sw=680` is an estimate. Whether the instrument cluster changes its colours for a theme that is not coded is not known.
- **The merged version as a whole has not been checked in a car.** The walk over the screens on the bench has not been repeated since the last change to 02.
- **Other firmware.** The scripts of this fork were run only on the files of 44.06.44.22. For 44.07.33.32, 44.07.05.22 and 44.02.16.52 the patches are upstream's, unchanged.
- A real iPhone, an Android Auto phone, a real instrument cluster, sound. On the bench the track text was handed over past the media player.
- A real loss of power while writing. Killing a script is not the same.

## Updating a NAC

Follow [Updating from an older version](README.md#updating-from-an-older-version): reinstall **every** feature you have from this folder. Your settings are kept.

Coming from an earlier state of this fork: `sh uninstall-all.sh` lists what is installed. Remove `12-hotspot-autostart`, `11-hotspot-autostart`, `11-carplay-60fps` and `13-carplay-60fps` there (`sh uninstall-all.sh 11 12 13`); they are not part of this version. The older `10-carplay-cluster-info`, `11-carplay-drag` and `12-carplay-cover` go by themselves when you install **05 and 10**: do that first, then the removal. Your switches in the `config` of the old ones are not carried over. If your 02 switched the hotspot on by itself (24.12), switch it on in the NAC's menu once.

## Every changed file

Compared with v2.0 (commit `1e07ce8`). Paths in `bin/` and `payload/` are in `pack-fork.bin`, except for `payload/config` of 02 and 03:

| Files | Change |
|---|---|
| `_framework/hold.sh` | new: hang-up protection and the lock |
| `_framework/open.sh` | also opens `pack-fork.bin` |
| `*/pack-fork.bin` | new: our changed files, packed |
| `_framework/boot-apply.sh`, `_framework/nac-unchained.service` | exit code, log, `ExecStart=-` |
| `_framework/uninstall-framework.sh` | also deletes leftover `*.new` files |
| `install-all.sh`, `uninstall-all.sh` | hang-up protection, one lock for the whole run, a line with the result |
| `uninstall-all.sh` | removes an installed feature that this copy has no folder for, by its own undo; `12-carplay-cover` counts as part of 10 |
| `install.sh`, `uninstall.sh` of 01–10 | hang-up protection and the lock; 05 also replaces an old `11-carplay-drag` |
| `check-clean.sh` of 02, 04, 05, 06, 07, 08 | exit code; 05 also knows the byte of the dropped 60 pictures per second and accepts a missing `/dev/input` |
| `payload/feature-apply.sh` of 02, 03, 05, 06, 08, 09 | see the sections above |
| `02_Wireless_AA_CarPlay/payload/wireless-cp-run.sh` | CarPlay after a drop, whose CarPlay it is, Bluetooth, the kept log, starts `track-run.sh` |
| `02_Wireless_AA_CarPlay/bin/libnacu02ka.so` | new: the longer wait for a silent iPhone |
| `02_Wireless_AA_CarPlay/payload/track-run.sh`, `bin/libnacu02trk.so`, `bin/libnacu02trkp.so` | new: the track without a cable |
| `02_Wireless_AA_CarPlay/payload/wireless-aa-run.sh` | nothing asked and no mark kept while CarPlay runs, the hotspot back also with the client on |
| `02_Wireless_AA_CarPlay/payload/config`, `README.md`, `install.sh`, `uninstall.sh` | `CP_KEEP_LOG`, `CP_OWNER`, `CP_HOLD`, `CP_TRACK`, `CP_TRACK_COVER`, `CP_STALL_WAIT`, `CP_SLOW`, `CP_SLOW_MAX`, `AP_RETURN_CLIENT`, the kept log |
| `06_AA_Proxy_Cluster_Map/bases/fork-508-marker-up.config`, `fork-508-waze.config`, `fork-508-wide.config` | our three bases |
| `06_AA_Proxy_Cluster_Map/bin/nacu06-view`, `bin/libnacu06cpname.so`, `payload/carplay-view`, `payload/cluster-run.sh`, `payload/feature-apply.sh`, `install.sh`, `about.txt` | the iPhone's map from farther away |
| `02_Wireless_AA_CarPlay/bin/libnacu02cpturns.so`, `libnacu02trkp.so`, `payload/track-run.sh` | the maneuvers without a cable |
| `06_AA_Proxy_Cluster_Map/install.sh`, `about.txt`, `README.md` | answers 7 and 8, documentation |
| `09_Themes_Menus/payload/allthemes.sh`, `payload/config` | new: all 8 themes |
| `09_Themes_Menus/install.sh`, `check-clean.sh`, `payload/apply.sh`, `selfcheck.sh`, `confirm.sh`, `feature-apply.sh` | the seventh and eighth file laid over at boot, the config |
| `payload/config` of 03 | one comment line |
| `payload/payload.md5` of 08, 09 | new checksum of `feature-apply.sh` |
| `README.md`, `FORK_CHANGES.md` | documentation |
