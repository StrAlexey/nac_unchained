# 10 — Misc Stuff

Small improvements, each with its own switch: the "Navi" key opens Android Auto or CarPlay, and the instrument cluster shows more of the phone's music. All of them are on after the installation. Installation and removal are described in the [main README](../README.md).

| Switch | Stock | Switched on |
|---|---|---|
| `NAVI_KEY` | the "Navi" key always opens the built-in navigation | while Android Auto or CarPlay is running, it opens the phone: as you left it or its map, [you choose](#the-navi-key) |
| `CARPLAY_TEXT` | CarPlay: "iPod" and an empty note on the cluster | title, artist and album. The source is still named "iPod" |
| `CARPLAY_COVER` | CarPlay: no cover on the cluster | the cover is there too (only together with `CARPLAY_TEXT`) |
| `COVER_FRESH` | iPhone: the first cover since the phone was connected stays | the cover changes with the track, on the cluster and on the NAC's Music screen |
| `AA_TRACK_TEXT` | Android Auto on an old (pre-facelift) cluster: only the cover | title, artist and album too. The source is named "USB" |
| `COVER_NO_LEAK` | every cover keeps up to 270 KB of the NAC's memory until the next reboot | the memory is free again as soon as the cover has been read. Nothing changes on the screens |

**`CARPLAY_TEXT`, `CARPLAY_COVER` and `COVER_FRESH` also work in wireless CarPlay** if feature [02](../02_Wireless_AA_CarPlay/README.md) from the same release is installed. With an older 02 they need the iPhone on a cable.

**`COVER_NO_LEAK` works for the covers of every source:** Android Auto, CarPlay, a USB stick.

## The "Navi" key

This is the button that opens the NAC's navigation. While Android Auto or CarPlay is running, a short press opens the phone instead. `NAVI_KEY` sets what you see then:

| `NAVI_KEY` | A short press opens |
|---|---|
| `2` (default) | Android Auto or CarPlay **as you left it**: the map, the music or any other app |
| `1` | the **map** of the phone, even if something else was open there |
| `0` | the built-in navigation, as from the factory |

**With `1` and `2`, hold the key for 2 seconds to open the built-in navigation.** Without Android Auto or CarPlay, for example while the phone is only charging, a short press opens it too.

**To change it,** run one of these on the NAC. It works from the next press, no reboot.

The map of the phone:

```sh
sed -i s/^NAVI_KEY=.*/NAVI_KEY=1/ /opt/nac-unchained/features/10-misc-stuff/config
```

The phone as you left it:

```sh
sed -i s/^NAVI_KEY=.*/NAVI_KEY=2/ /opt/nac-unchained/features/10-misc-stuff/config
```

- **Not installed yet?** Change the line `NAVI_KEY=2` in `10_Misc_Stuff/payload/config` before you copy the folder to the NAC. This works for an update from an older version too.
- **To switch it off,** set `0`, run `feature-apply.sh` and reboot, as with the other [switches](#switches). To switch it back on, do the same with `1` or `2`.
- **Which map opens with `1`** is up to the phone. An iPhone opened the one used last, Apple Maps or Waze. Google Maps on an iPhone was not tried yet.
- **Tried on a NAC so far:** `2` with Android Auto on a cable. `1` with Android Auto on a cable, and with CarPlay both on a cable and wireless. The rest was only checked on a PC.

## Switches

They are in `/opt/nac-unchained/features/10-misc-stuff/config` on the NAC (`1` = on, `0` = off, and `NAVI_KEY` has [`2`](#the-navi-key) as well). After a change:

```sh
sh /opt/nac-unchained/features/10-misc-stuff/feature-apply.sh
```

and reboot the NAC. To see what is on:

```sh
sh /opt/nac-unchained/features/10-misc-stuff/feature-apply.sh --status
```

## `AA_TRACK_TEXT` — Android Auto track text on an old cluster

Pre-facelift instrument clusters show only the cover for Android Auto music. With this switch they show the title, album, artist and cover:

<img src="images/aa-track-text-508.jpg" width="60%" alt="Android Auto track on the cluster of a Peugeot 508 II: cover, title, album and artist under the label USB">

- The source is called **"USB"** on the cluster: old clusters have no label and no text lines for Android Auto.
- **A new cluster shows the track with and without this switch.** There it changes the name of the source, "USB" instead of "Android Auto", and the short track line shows the artist after the title instead of the album. To get the stock look back, run these one by one:

  ```sh
  sed -i s/^AA_TRACK_TEXT=1/AA_TRACK_TEXT=0/ /opt/nac-unchained/features/10-misc-stuff/config
  ```
  ```sh
  sh /opt/nac-unchained/features/10-misc-stuff/feature-apply.sh
  ```
  ```sh
  reboot
  ```
- Tried on a Peugeot 508 II SW (2019), with the phone's Bluetooth media audio **off**. Not yet tried with it on.

## Good to know

- **Install 06 from the same release.** An older 06 does not recognise the file that `COVER_FRESH` changes and switches the CarPlay maneuvers off. The installer warns about it.
- **You have the version from pull request 58?** Install this one over it. Your `AA_TRACK_TEXT` stays as it was.
- **You tried the branch of pull request 10?** The installer removes its features 10 and 12 and takes their place. Its feature 11 is part of 05 now: remove it with `sh 11_CarPlay_Map_Drag/uninstall.sh` of that branch, then install 05.
- **Is the memory freed?** Listen to a few tracks with covers, then run this. It must print `0`; on a stock NAC it prints how many covers have been shown since the last reboot.

  ```sh
  ls -l /proc/*/fd 2>/dev/null | grep -c picture.tga
  ```
- **Going back to feature 10 of an older release:** uninstall this one first. The older version does not know the newer switches and would leave them in place.
- A real iPod and CarPlay have the same name on the cluster.

## Thanks

- [iharkh](https://github.com/iharkh): the CarPlay text and covers ([PR 10](https://github.com/Omelnyk55/nac_unchained/pull/10)).
- [Legioner23](https://github.com/Legioner23): Android Auto on old clusters ([issue 50](https://github.com/Omelnyk55/nac_unchained/issues/50)), the first version of this feature and the test on a 508 ([PR 58](https://github.com/Omelnyk55/nac_unchained/pull/58)).
