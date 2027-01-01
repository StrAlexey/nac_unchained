# 08 — Rear Camera Tweaks

The rear camera on the whole wide screen: sharper, with more contrast and a button for every view. Installation and removal are described in the [main README](../README.md).

**Updating from v2.1 or older? The camera will look different.** The buttons are on the left now, and the contrast is stronger. You can have the old look back: [change two lines](#settings).

[The camera screen](#the-camera-screen) · [Cars with two cameras](#cars-with-two-cameras) · [Settings](#settings) · [If something is wrong](#if-something-is-wrong) · [Good to know](#good-to-know)

## The camera screen

<img src="images/camera-screen.webp" width="100%" alt="The camera screen: five buttons at the left edge, the picture of the camera in the middle, the car with its parking sensors on the right">

| No. | What it is |
|---|---|
| 1 | closes the camera |
| 2 | standard view. You see more to the left and to the right than on the factory screen |
| 3 | 180° view, the whole width beside the buttons |
| 4 | zoom view: from above, close to the bumper |
| 5 | AUTO mode: the view is chosen for you |
| 6 | the car from above, with its parking sensors |

One touch is enough for each view. The framed button is the one you chose. A mark at the left edge shows the view that is on the screen now.

<img src="images/camera-views.webp" width="100%" alt="The 180° view, the zoom view, the screen of a car with two cameras, and the screen with the bar at the bottom">

Both pictures were made on a PC. The buttons and the car are the real ones, what the camera sees is drawn.

## Cars with two cameras

08 finds out by itself whether your car has one camera or two, a front and a rear one (VP2). You do not have to set anything.

- **The picture is only stretched.** It comes ready from a box outside the NAC. Everything looks 1.3 times wider, and you do not see more than before.
- **The buttons are the same.** The icons of the standard and the zoom view show which camera is on, the front or the rear one.
- **To keep the factory screen,** set `TWO_CAMERAS=0` in the [settings](#settings).
- With feature [10](../10_Misc_Stuff/README.md#the-car-key) the "Car" key turns the camera on.

**Nobody has tried this in a car yet.** It works on my bench, but without that box.

## Settings

They are in `/opt/nac-unchained/features/08-rear-camera/config` on the NAC. **A change works after a reboot,** there is nothing else to run. An update keeps your settings and adds the new lines.

| Line | Default | What it does |
|---|---|---|
| `MENU` | `left` | where the buttons are. `left`: at the left edge, the picture is as high as the screen. `bottom`: in a bar at the bottom, as before v2.2; the picture is wider, but not as high |
| `VIEW` | `wide` | what you see in the standard and the zoom view. `wide`: more to the left and to the right, in true proportions. `stretched`: the same as on the factory screen, only stretched: 1.3 times wider, with `MENU=bottom` 1.9 times. Does nothing with two cameras |
| `CONTRAST` | `100` | from `0` to `100`. `100`: black is black, the colours are stronger. `0`: the picture as the camera gives it, as before v2.2. In the dark the contrast gets weaker by itself (with two cameras it stays the same) |
| `TWO_CAMERAS` | `1` | [cars with two cameras](#cars-with-two-cameras). `0`: 08 switches itself off there. To switch it back on, set `1` and run `install.sh` of 08 again |
| `WORDS` | | fine tuning. Usually there is nothing to change |

To change a line, run one of these commands on the NAC, then `reboot`.

The bar at the bottom, as before:

```
sed -i s/^MENU=.*/MENU=bottom/ /opt/nac-unchained/features/08-rear-camera/config
```

The contrast as before:

```
sed -i s/^CONTRAST=.*/CONTRAST=0/ /opt/nac-unchained/features/08-rear-camera/config
```

The factory view, stretched:

```
sed -i s/^VIEW=.*/VIEW=stretched/ /opt/nac-unchained/features/08-rear-camera/config
```

Only a sharper picture in its factory place, without the wide screen (`MENU`, `VIEW` and `TWO_CAMERAS` do nothing then):

```
sed -i /^WORDS=/s/full=1/full=0/ /opt/nac-unchained/features/08-rear-camera/config
```

To go back, run the same command with the value from the table (in the last one swap `1` and `0`).

**To find the contrast you like,** you do not have to reboot every time. Turn the camera on, run this and repeat it with other numbers. The picture changes within a second:

```
sed -i s/$/\ contrast=60/ /tmp/nacu08-cam
```

It lasts until the reboot. Then put your number into `CONTRAST`. If `CONTRAST` is `0` now, turn the camera off and on once: the stronger colours come only then.

## If something is wrong

This command shows whether 08 is on, and if not, why:

```
sh /opt/nac-unchained/features/08-rear-camera/feature-apply.sh --status
```

- **The camera is suddenly as from the factory?** 08 switches itself off when something fails. It also does so if the NAC was switched off three times in a row in the first 45 seconds after its start. Run `install.sh` of 08 again and reboot.
- **You updated the firmware of the NAC?** 08 stays off until you run its `install.sh` again.

## Good to know

- **The first minute after the NAC starts:** the buttons and the car come later than the picture. After that they come almost together, in about half a second.
- **Some 208 and 508:** 08 does not know their standard view yet ([issue 104](https://github.com/Omelnyk55/nac_unchained/issues/104), [issue 12](https://github.com/Omelnyk55/nac_unchained/issues/12)). It is stretched then, you do not see more than on the factory screen.
- **Automatic parking:** its screens use the whole width too and keep their bar at the bottom. Checked only on a PC so far.
- **You have to close the camera twice?** When the sensors see something near the car, the NAC shows their screen after the camera. It does the same without 08.
- **A smaller screen** (1280×720 or 800×480) has no room for a wider picture. The camera stays in its factory place, only sharper and with more contrast. With two cameras 08 does not install there.
- **Only for Visiopark,** the camera with the 180° and the zoom view. A plain rear camera without them does not change.
- **About 25 frames per second** on the whole screen. The factory picture has 30, but it is smaller. With two cameras it is 30.
- Full screen from feature 03 is not needed for the wide camera.
