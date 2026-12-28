# 02 — Wireless Android Auto and CarPlay

Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot. Installation and removal are described in the [main README](../README.md).

## Trade-offs

This feature works, but with trade-offs. Read them before installing.

- **The NAC must be a Wi-Fi hotspot.** The phone connects to the NAC's own hotspot. The hotspot is switched on in the NAC's menu: turn the switch, then press OK twice; the switch alone starts nothing. The NAC remembers it and brings the hotspot up by itself after the next start. The feature does not work while the NAC is connected to another Wi-Fi network as a client.
- **Android Auto needs the head unit server on the phone.** Wireless Android Auto works only when the phone runs its head unit server. Enable it in Android Auto's developer settings ("Start head unit server").
- **Bluetooth is off during a wireless session.** Wi-Fi and Bluetooth share one radio chip in the NAC. With Bluetooth on, a wireless session lags badly and drops. For Android Auto the feature switches the NAC's Bluetooth off when the session starts and back on about 3 seconds after it ends. During CarPlay the NAC does this by itself.
- **CarPlay waits for Bluetooth.** The NAC can only prove itself to the iPhone over Bluetooth. So when the hotspot comes up, CarPlay opens on it once the iPhone is connected over Bluetooth, after 90 seconds at the latest. Before, an iPhone that was faster over Wi-Fi was refused and did not try again until its Bluetooth was switched off and on. `CP_BT_FIRST=0` in the `config` switches the wait off.
- **CarPlay belongs to one device.** The one that has it keeps it: an iPhone or an adapter on the cable, or the first phone in the hotspot. Other phones and laptops can use the hotspot meanwhile, but get no CarPlay. After a drop the place is kept for 60 seconds. `CP_OWNER=0` in the `config` switches this off.
- **The track of wireless CarPlay needs firmware 44.06.44.22.** Title, artist, album and cover then show in the Music app and on the instrument cluster, as with a cable. It was checked in one car (Peugeot 508) with feature 10 installed. `CP_TRACK=0` in the `config` switches it off, `CP_TRACK_COVER=0` leaves out the cover.
- **The maneuvers over the hotspot** come the same way, when feature 06 is installed with `CARPLAY_TURNS=1`. They show on the cluster's navigation widget as with a cable. Apple Maps, Google Maps and Yandex Navigator give them, Waze does not. Firmware 44.06.44.22 only. `CP_TURNS=0` in the `config` switches them off.
- **CarPlay can still stutter.** The NAC's Wi-Fi works on 2.4 GHz only, and that band is narrow and crowded.
- **A session can still drop, but the main cause is dealt with.** The NAC's Wi-Fi sometimes froze for 10 seconds, and most sessions had ended by then. The feature now ends such a freeze after about 0.1 seconds. For a longer one the NAC waits 18–21 seconds for the iPhone instead of 9–12. If a CarPlay session still drops, the feature restores it by itself. If it does not, please send `/var/temp/nacu02-wireless.log` and `/var/temp/nacu02-wireless.log.1`. They survive a restart of the NAC and hold no names or addresses.

## Settings

They are in `/opt/nac-unchained/features/02-wireless-aa/config` on the NAC. Usually there is nothing to change.

| Line | Default | What it does |
|---|---|---|
| `CARPLAY` | `1` | wireless CarPlay. `0`: only wireless Android Auto |
| `WIFI_BUS` | `1` | ends the freezes of the NAC's Wi-Fi, for both phones. `0`: off |
| `CP_BT_FIRST` | `90` | how many seconds CarPlay on a new hotspot waits for the iPhone's Bluetooth. `0`: no wait |
| `CP_OWNER` | `1` | CarPlay belongs to one device. `0`: any phone may take it |
| `CP_TRACK`, `CP_TRACK_COVER` | `1` | the track and the cover of wireless CarPlay. `0`: off |
| `CP_TURNS` | `1` | the manoeuvres of the iPhone's navigator on the cluster over the hotspot, together with feature 06. `0`: off |
| `CP_STALL_WAIT` | `1` | the NAC waits 18–21 seconds for a silent iPhone. `0`: 9–12, as from the factory |
| `BT_OFF` | `1` | Bluetooth is off during a wireless Android Auto session. `0`: it stays on, and the session lags. This line does nothing with CarPlay |
| `PORT` | `5277` | the port of the head unit server. Change it only if you changed it on the phone |

A line that begins with `#` shows the default. Remove the `#` to change it. Then run this and reboot:

```
sh /opt/nac-unchained/features/02-wireless-aa/feature-apply.sh
```

**You had set `BT_OFF=0` because CarPlay did not come back after a drop?** That is fixed ([issue 76](https://github.com/Omelnyk55/nac_unchained/issues/76)). Set it back to `1`, or Android Auto lags.

**Going back to release v1.6 or older:** first remove this version with its own `uninstall.sh`. The older one does not know the part that ends the Wi-Fi freezes and would leave it on the NAC.
