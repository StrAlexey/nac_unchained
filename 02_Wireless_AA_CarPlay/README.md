# 02 — Wireless Android Auto and CarPlay

Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot. Installation and removal are described in the [main README](../README.md).

## Trade-offs

This feature works, but with trade-offs. Read them before installing.

- **The NAC must be a Wi-Fi hotspot.** The phone connects to the NAC's own hotspot. The hotspot is switched on in the NAC's menu: turn the switch, then press OK twice; the switch alone starts nothing. The NAC remembers it and brings the hotspot up by itself after the next start. The feature does not work while the NAC is connected to another Wi-Fi network as a client.
- **Android Auto needs the head unit server on the phone.** Wireless Android Auto works only when the phone runs its head unit server. Enable it in Android Auto's developer settings ("Start head unit server").
- **Bluetooth is switched off during a wireless session.** Wi-Fi and Bluetooth share one radio chip in the NAC. With Bluetooth on, a wireless Android Auto or CarPlay session lags badly and drops. So the feature switches the NAC's Bluetooth off when a wireless session starts and back on after it ends: at once after CarPlay, about 3 seconds later after Android Auto.
- **CarPlay belongs to one device.** The one that has it keeps it: an iPhone or an adapter on the cable, or the first phone in the hotspot. Other phones and laptops can use the hotspot meanwhile, but get no CarPlay. After a drop the place is kept for 60 seconds. `CP_OWNER=0` in the `config` switches this off.
- **The track of wireless CarPlay needs firmware 44.06.44.22.** Title, artist, album and cover then show in the Music app and on the instrument cluster, as with a cable. It was checked in one car (Peugeot 508) with feature 10 installed. `CP_TRACK=0` in the `config` switches it off, `CP_TRACK_COVER=0` leaves out the cover.
- **CarPlay is unstable for now.** The NAC's Wi-Fi works on 2.4 GHz only, and that band is too narrow and too crowded for a steady CarPlay video stream. Expect stutters and dropped sessions. The Wi-Fi chip also stands still for about 10 seconds now and then; the picture then freezes. The feature makes the NAC wait 18–21 seconds for the iPhone instead of 9–12, so that the session can go on after it (`CP_STALL_WAIT=0` in the `config` switches this off). After a drop, the feature restores the session by itself. If it does not, please send `/var/temp/nacu02-wireless.log` and `/var/temp/nacu02-wireless.log.1`. They survive a restart of the NAC and hold no names or addresses.
