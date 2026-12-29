# 02 — Wireless Android Auto and CarPlay

Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot. Installation and removal are described in the [main README](../README.md).

## The song and the maneuvers in wireless CarPlay

- **The song:** title, artist, album and cover on the NAC's Music screen, as with a cable. With feature [10](../10_Misc_Stuff/README.md), on the instrument cluster too.
- **The maneuvers on the instrument cluster:** with feature [06](../06_AA_Proxy_Cluster_Map/README.md) from the same release. Apple Maps always, Google Maps not always at the start of a route, Waze never. It is the same with a cable. The first one comes about 15 seconds after CarPlay starts.

Both are on after the installation, see `CP_TRACK` in the [settings](#settings).

## Trade-offs

This feature works, but with trade-offs. Read them before installing.

- **The NAC must be a Wi-Fi hotspot.** The phone connects to the NAC's own hotspot. The hotspot is switched on from the NAC's menu. The feature does not work while the NAC is connected to another Wi-Fi network as a client.
- **Android Auto needs the head unit server on the phone.** Wireless Android Auto works only when the phone runs its head unit server. Enable it in Android Auto's developer settings ("Start head unit server").
- **Bluetooth is off during a wireless session.** Wi-Fi and Bluetooth share one radio chip in the NAC. With Bluetooth on, a wireless session lags badly and drops. For Android Auto the feature switches the NAC's Bluetooth off when the session starts and back on about 3 seconds after it ends. During CarPlay the NAC does this by itself.
- **CarPlay can still stutter.** The NAC's Wi-Fi works on 2.4 GHz only, and that band is narrow and crowded.
- **A session can still drop, but the main cause is dealt with.** The NAC's Wi-Fi sometimes froze for 10 seconds, and most sessions had ended by then. The feature now ends such a freeze after about 0.1 seconds. If a CarPlay session still drops, the feature restores it by itself.
- **The radio may stop when an iPhone connects.** A few seconds after the start of wireless CarPlay the NAC can switch to the iPhone's music by itself. If you do not want that, set `CP_TRACK=0`.

## Settings

They are in `/opt/nac-unchained/features/02-wireless-aa/config` on the NAC. Usually there is nothing to change.

| Line | Default | What it does |
|---|---|---|
| `CARPLAY` | `1` | wireless CarPlay. `0`: only wireless Android Auto |
| `CP_TRACK` | `1` | wireless CarPlay: the title, artist and album of the song. `0`: none, and no maneuvers on the cluster without a cable either |
| `CP_TRACK_COVER` | `1` | the cover too (only together with `CP_TRACK`). `0`: text only |
| `WIFI_BUS` | `1` | ends the freezes of the NAC's Wi-Fi, for both phones. `0`: off |
| `BT_OFF` | `1` | Bluetooth is off during a wireless Android Auto session. `0`: it stays on, and the session lags. This line does nothing with CarPlay |
| `PORT` | `5277` | the port of the head unit server. Change it only if you changed it on the phone |

A line that begins with `#` shows the default. Remove the `#` to change it. Then run this and reboot:

```
sh /opt/nac-unchained/features/02-wireless-aa/feature-apply.sh
```

**There is no `CP_TRACK` in your `config`?** The file is from an older release, and the installer keeps it. The song and the cover are on all the same. To switch them off, add the line `CP_TRACK=0`.

**You had set `BT_OFF=0` because CarPlay did not come back after a drop?** That is fixed ([issue 76](https://github.com/Omelnyk55/nac_unchained/issues/76)). Set it back to `1`, or Android Auto lags.

**Going back to an older release:** first remove this version with its own `uninstall.sh`. The older one does not know the newer parts and would leave them on the NAC.

## Thanks

- [StrAlexey](https://github.com/StrAlexey): how to get the song and its cover in wireless CarPlay ([issue 88](https://github.com/Omelnyk55/nac_unchained/issues/88)).
