# 02 — Wireless Android Auto and CarPlay

Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot. Installation and removal are described in the [main README](../README.md).

## Trade-offs

This feature works, but with trade-offs. Read them before installing.

- **The NAC must be a Wi-Fi hotspot.** The phone connects to the NAC's own hotspot. The hotspot is switched on from the NAC's menu; feature 12 does it by itself after every start. The feature does not work while the NAC is connected to another Wi-Fi network as a client.
- **Android Auto needs the head unit server on the phone.** Wireless Android Auto works only when the phone runs its head unit server. Enable it in Android Auto's developer settings ("Start head unit server").
- **Bluetooth is switched off during a wireless session.** Wi-Fi and Bluetooth share one radio chip in the NAC. With Bluetooth on, a wireless Android Auto or CarPlay session lags badly and drops. So the feature switches the NAC's Bluetooth off when a wireless session starts and back on about 3 seconds after it ends.
- **CarPlay is unstable for now.** The NAC's Wi-Fi works on 2.4 GHz only, and that band is too narrow and too crowded for a steady CarPlay video stream. Expect stutters and dropped sessions. After a drop, the feature restores the session by itself. If it does not, please send `/var/temp/nacu02-wireless.log` and `/var/temp/nacu02-wireless.log.1`. They survive a restart of the NAC and hold no names or addresses.
