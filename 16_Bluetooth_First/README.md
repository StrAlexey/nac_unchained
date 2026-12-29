# 16 Bluetooth First

For wireless CarPlay over the NAC's own hotspot. After a start of the NAC the iPhone may open CarPlay some seconds before its Bluetooth talk with the NAC is there. The NAC then has no certificate, the session ends, and the iPhone does not try again by itself. With this feature CarPlay on the hotspot opens only once that talk is there. Only for firmware 44.06.44.22. It needs feature 02 and changes nothing in it.

- **How:** a chain of its own, `NACU16`, stands before the firewall rules of 02 and holds back what they open for CarPlay. It goes when the iPhone's Bluetooth talk is there, at the latest after `WAIT_BT` seconds (90), and comes back when the hotspot goes down.
- **If CarPlay still does not come** within `RETRY` seconds (15), the NAC's Bonjour service is restarted once, so that the NAC looks for the iPhone again.
- **Not touched:** CarPlay on a cable or through an adapter, wireless Android Auto, the internet of the phone, SSH.
- **Safety:** the firewall is touched only after the NAC has loaded its own rules, and only when a hotspot comes or goes. When the program ends in any way, the chain is taken away.
- It works at once, no reboot; a hotspot that is up already is not held back.
- Settings: `/opt/nac-unchained/features/16-bluetooth-first/config`, then `sh feature-apply.sh` there. `WAIT_BT=0`: it does not wait. Its log: `/tmp/nacu16-first.log`.
- The same waiting worked in a car inside our former version of 02. As a feature of its own it has been tested on the PC only.
