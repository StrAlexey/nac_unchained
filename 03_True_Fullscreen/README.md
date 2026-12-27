# 03 — True Fullscreen

Android Auto and CarPlay across the whole 1920×720 screen, no side panels. Installation and removal are described in the [main README](../README.md).

## On the screen

**CarPlay.** The whole screen from edge to edge, without the NAC's side panels:

<img src="images/carplay-fullscreen.webp" width="100%" alt="CarPlay across the whole screen of the NAC, without the side panels">

## Settings

Four switches for special cases are in `/opt/nac-unchained/features/03-fullscreen/config` on the NAC. All are off by default. Turn one on only if you have the problem it is for.

| Problem | Set | What it does |
|---|---|---|
| Android Auto reacts to touches seconds late, while the NAC's own screens are quick (seen with some Xiaomi phones) | `AA_LOW_RES=1` | the phone sends 1280×720 instead of 1920×1080, and the NAC enlarges it |
| CarPlay reacts to touches late or stutters, while the NAC's own screens are quick | `CARPLAY_LOW_RES=1` | the iPhone draws 1280×480 instead of 1920×720, and the NAC enlarges it |
| CarPlay stands 8 pixels too far to the right: a dark strip on the left, the right edge cut off (seen on a Peugeot 508 SW) | `CARPLAY_WIDTH=1912` | the CarPlay picture becomes 8 pixels narrower and fits |
| CarPlay: purple or green blocks over the moving map (seen with Waze), or the picture stands still for 2–3 seconds and comes back broken | `CARPLAY_BWB_OFF=1` | CarPlay's video decoder works without BWB, a part of the NAC's video chip that can hang on some video. It may help, this is not proven yet: [how to try it](#purple-or-green-blocks-over-the-map-in-carplay) |

After a change, run this and reboot:

```
sh /opt/nac-unchained/features/03-fullscreen/feature-apply.sh
```

If something in the `config` cannot be used, the command says so in lines that begin with `!!`: the number of the line and what is wrong with it. The rest of the `config` works as usual. This also finds letters that only look right, such as a Cyrillic `С` in a line copied from a comment.

- **Both `LOW_RES` switches:** the picture still fills the whole screen, with icons of the same size, but it is a bit softer. If your phone does not lag, keep `0`.
- **`AA_LOW_RES=1` and feature 04:** do not combine them. The map that 04 puts on the cluster becomes small, with black bars. Feature 06 is not affected.
- **`CARPLAY_WIDTH=1912` on a normal screen:** a strip of 8 pixels on the right shows the NAC's own screen. Put `1920` back.
- **Do CarPlay frames really come late?** Run `dlt-receive -a 127.0.0.1 | grep Late` and scroll CarPlay for a minute. Every `Late frame` line is a frame that came too late. Compare `CARPLAY_LOW_RES=0` with `1`.
- **Going back to v1.6 or older:** first set both `LOW_RES` switches and `CARPLAY_BWB_OFF` to `0` and `CARPLAY_WIDTH` to `1920`, and run the command above, or remove 03 with its current `uninstall.sh`. Older versions cannot undo these changes.

### Purple or green blocks over the map in CarPlay

The NAC's video chip can hang on some frames of the CarPlay video, that can happen on Waze map and is shown in the form of purply pixelated goo. I suspect one part of that chip, called BWB, and `CARPLAY_BWB_OFF=1` makes CarPlay work without it.

**This is not proven yet.** I have never seen that on my test setup, but if you see some purple stuff in Waze map - you can try turning this on.

1. Turn it on:
   ```
   sed -i s/CARPLAY_BWB_OFF=0/CARPLAY_BWB_OFF=1/ /opt/nac-unchained/features/03-fullscreen/config
   sh /opt/nac-unchained/features/03-fullscreen/feature-apply.sh
   reboot
   ```
   The second command must say `CarPlay's video decoder: without BWB (reboot to apply)`.
2. Use CarPlay the way the purple goo usually appears.
3. If that didn't help, turn off:
   ```
   sed -i s/CARPLAY_BWB_OFF=1/CARPLAY_BWB_OFF=0/ /opt/nac-unchained/features/03-fullscreen/config
   sh /opt/nac-unchained/features/03-fullscreen/feature-apply.sh
   reboot
   ```

Android Auto is not affected.