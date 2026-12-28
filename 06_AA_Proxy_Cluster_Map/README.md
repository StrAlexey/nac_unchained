# 06 — AA Proxy Cluster Map

The phone's navigation on the instrument cluster. Installation and removal are described in the [main README](../README.md).

**Updating from v1.6 or older? Just press Enter when the installer asks about your car.** Your settings stay as they are. The numbers mean other settings than before: 2 was Visteon, now it is a 3008 after the facelift.

[Settings for your car](#settings-for-your-car) · [If the picture is not in the right place](#if-the-picture-is-not-in-the-right-place) · [How to change a setting](#how-to-change-a-setting) · [How the maps are set](#how-the-maps-are-set) · [Other settings](#other-settings) · [Examples](#examples) · [Old names and new ones](#old-names-and-new-ones)

## On the cluster

**Full view.** The phone's map across the cluster. The next maneuver, the lanes and the arrival time are on the cluster's own navigation widget on the right:

<img src="images/full-view.webp" width="100%" alt="Full view: the phone's map across the cluster, the maneuver on the right">

**Personal view.** The map in the window of the right dial, with the maneuver above it; the music on the left:

<img src="images/personal-view.webp" width="100%" alt="Personal view: the map in the right dial, the music on the left">

**Driving view.** The map in the right dial next to the driving assistance picture:

<img src="images/driving-view.webp" width="100%" alt="Driving view: the map in the right dial next to the car">

All three photos: Android Auto with Google Maps.

## What it does

- **Android Auto and CarPlay.** The map from the phone appears on the instrument cluster with both Android Auto and CarPlay.
- **Every map in the size of your cluster.** Cars have different room for the maps. The installer reads the sizes from the NAC, so you do not have to look for them.
- **Ready-made settings for six cars.** The installer shows the list, see [Settings for your car](#settings-for-your-car).
- **Factory maneuver cards with Android Auto and CarPlay.** Next to the map, the cluster shows the factory turn-by-turn cards for the next maneuver. With CarPlay it works with the iPhone on a cable, and over the hotspot together with feature 02 of this fork (firmware 44.06.44.22). Apple Maps and Google Maps give their maneuvers to the car, Waze on CarPlay does not: with Waze there is only the map.
- **Phone calls with CarPlay.** With the iPhone on a cable, the maneuvers, the track title and the cover keep updating during a phone call. In releases v1.5 and v1.6 they could freeze a few seconds into the call ([issue 66](https://github.com/Omelnyk55/nac_unchained/issues/66)).

## Settings for your car

The installer asks which base fits your car. A base is a ready-made settings file from the folder `bases/`:

| Base | Car | Seen on a real cluster |
|---|---|---|
| `CIROCCO-3008` | Peugeot 3008 and 5008 from before the 2020 facelift | yes, all three maps with both phones |
| `CIROCCO-3008FL` | Peugeot 3008 and 5008 since the 2020 facelift | yes, all three maps with both phones |
| `CIROCCO-508` | Peugeot 508, second generation (2018 on) | not yet. Calculated from owners' photos |
| `CIROCCO-C5AIRCROSS` | Citroën C5 Aircross whose small map is square | the small maps of Android Auto, by an owner. The rest is calculated |
| `VISTEON-2008` | Peugeot 2008, second generation (2019 on) | CarPlay, by an owner. Android Auto is calculated |
| `VISTEON-CORSA` | Opel Corsa F (2019 on) | Android Auto, by an owner. CarPlay is calculated |
| `FORK-508-MARKER-UP` | Peugeot 508, settings of this fork from before v2.0: the car marker above the odometer bar | no. Android Auto and CarPlay numbers are owners' reports |
| `FORK-508-WAZE` | the same for Waze | no. Its CarPlay line is an estimate |
| `FORK-508-WIDE` | Peugeot 508: the iPhone's map from farther away, the car marker in the middle with every navigator. Android Auto as in `CIROCCO-508` | the version before this one, in one car. This one not yet |

**Your car is not in the list?** Press Enter. On the first installation that gives you the common settings, and the maps still take the sizes that your NAC names. Later, Enter keeps what you have.

**C5 Aircross:** there are two kinds of cluster. The base is for the one with a square small map. If your small map is wide, use the common settings.

**To choose a base later,** run the installer with its name. Then reboot the NAC with the phone unplugged:

```
sh 06_AA_Proxy_Cluster_Map/install.sh base=cirocco-3008fl
```

- Use the name, not the number: the numbers may change in a later release.
- The list is longer than this table? Then files of an older version are still in the folder `bases/`. Go by the names above.
- A base replaces your settings. If you had edited them, the old file stays next to the new one as `config.before-base`.
- Back to the common settings: `sh 06_AA_Proxy_Cluster_Map/install.sh --reset`. An edited `config` is kept in the same way.

**A wireless CarPlay adapter.** The NAC offers the cluster to the adapter as a second screen. An adapter that does not support one may then draw CarPlay in the size of the cluster, small in the middle of the main screen. Seen with a Baseus BS-CG027 (firmware `24053015.2731.2`, Peugeot 508). The feature cannot be used with CarPlay over such an adapter: set `CARPLAY=0` in the `config`, run `feature-apply.sh` and reboot. CarPlay is full size again, without a map on the cluster. The map of Android Auto stays.

**A base of your own.** Copy the closest file in `bases/` under a new name, for example `my-car.config`. Write in its first line what it is for: `# CAR: my own 3008`. Change the numbers, run `sh 06_AA_Proxy_Cluster_Map/install.sh` and choose it. The dialog of `install-all.sh` shows only the nine bases above.

### The iPhone's map from farther away: `FORK-508-WIDE`

```
sh 06_AA_Proxy_Cluster_Map/install.sh base=fork-508-wide
```

- The iPhone draws a picture of 1280×592 instead of 800×480. The scale is the same, so more of the map is on it. The program `nacu06-view` makes 800×480 of it for the cluster.
- With a route iOS keeps room for a card of the next turn at the left, also when it draws no card, and the marker moves to the right. `CARPLAY_PICTURE` leaves a strip of 16×340 in the middle: too narrow for that card, so every navigator puts the marker there, with a route and without.
- Where the marker comes to on the cluster is in the file `carplay-view` next to the `config`: one line, `*`, for every navigator. A bigger row (the second and the fourth number) brings the marker higher. A change counts within 2 seconds, without a restart.
- The heights differ a little from navigator to navigator. An app can get a line of its own: `app 640 480 640 480 Waze`. The iPhone tells the name of an app only with a route; until then the last one that had a route counts. The first such line needs `feature-apply.sh`, `CARPLAY_TURNS=1` for a cable or an adapter, and a reboot.
- **The strip has not been in a car yet.** It rests on the program code of iOS 26.1, on our own measurements and on [the same solution for a BMW](https://github.com/robertnisipeanu/idrive-apps/pull/354). Please look at Yandex Navigator, and at Apple Maps with a route: its map may come out farther away.
- It costs the NAC more: the decoder and `nacu06-view` work with nearly twice as many points. If the map stutters, go back.
- **Back:** `install.sh base=cirocco-508` and a reboot. `uninstall.sh` removes all of it with the rest of 06.

If you have found numbers that look better, please share your `config` and the model of your car.

## If the picture is not in the right place

If your car is in the list above, try its base first. Then find what you see and change only that. How to do it is described [below](#how-to-change-a-setting).

| What you see | What to change | Example |
|---|---|---|
| The car marker or the arrival card is hidden at the bottom | `inset_bottom`: a larger number moves them up. For Android Auto in the `PICTURE` line, for an iPhone in `CARPLAY_PICTURE` | [1](#1-the-car-marker-or-the-arrival-card-is-hidden-at-the-bottom) |
| With a route the arrival card shows at the bottom, without one the marker of Google Maps is hidden there | a second cut: `CROP_FULL_ROUTE`, `CROP_WINDOW_ROUTE` | [11](#11-two-cuts-with-a-route-and-without) |
| The car marker is on one side but should be in the middle, or the other way round | `inset_left` and `inset_right` | [2](#2-the-car-marker-further-to-the-left-or-right) |
| The text on the map is too small or too large | `density` | [3](#3-text-too-small-or-too-large) |
| The small or the pop-up map shows too little, or everything in it is too small | `CROP_WINDOW`, `CROP_POPUP` | [4](#4-the-small-map-nearer-farther-or-without-dark-strips) |
| Dark strips on both sides of the full map | `CROP_FULL` in the shape of its place | [5](#5-the-full-map-without-dark-strips) |
| An edge of a map is cut off, or the map does not reach the edge of its place | `SIZE_…`: write `auto` and run `install.sh` again. If the cluster comes from another car, write its size | [6](#6-a-cluster-from-another-car) |
| You do not want the map in the pop-up window | `SIZE_POPUP=0` | [7](#7-no-map-in-the-pop-up-window) |
| The full map fills only the upper part of the screen | the cluster shows all 480 rows but the NAC does not know it: `SIZE_FULL=800,480` | [8](#8-a-cluster-that-shows-all-480-rows-visteon-ds7) |
| Android Auto is fine, CarPlay is not | `CARPLAY_PICTURE` and the `CARPLAY_CROP_…` lines. `PICTURE` and `CROP_…` do nothing with an iPhone | [9](#9-the-same-margins-for-carplay-as-for-android-auto), [10](#10-a-cut-for-the-iphone-only) |
| iPhone, Google Maps or Waze with a route: the marker is at the side of the small map or outside it | move `CARPLAY_CROP_WINDOW` and `CARPLAY_CROP_POPUP` to the right: the marker is at column 565 then | [11](#11-two-cuts-with-a-route-and-without) |
| CarPlay through a wireless adapter is small in the middle of the main screen, or does not start | `CARPLAY=0`: the adapter cannot pass on a second screen | [12](#12-carplay-through-a-wireless-adapter) |
| Apple Maps: an even dark field instead of the map | none of these lines. Another app is navigating, for example Google Maps in the background, and Apple Maps has no route of its own. End that route or set it in Apple Maps | |

**The second arrow on Visteon.** To remove it, you need to telecode your instrument cluster.

## How to change a setting

1. Open `/opt/nac-unchained/features/06-aa-cluster-map/config` on the NAC and change a line. A line that begins with `#` is switched off: remove the `#` to use it.
2. Apply the change:

   ```
   sh /opt/nac-unchained/features/06-aa-cluster-map/feature-apply.sh
   ```

   If something cannot be used, the command says so in lines that begin with `!!`: which line, what is wrong and what is used instead. The rest of the `config` works as usual.
3. See what each map gets:

   ```
   sh /opt/nac-unchained/features/06-aa-cluster-map/feature-apply.sh --status
   ```

   <img src="images/maps-status.webp" width="100%" alt="The output of --status: the sizes, the cut, the place on the cluster and what comes of it">

4. Let it take effect:
   - you changed only `PICTURE` or `CARPLAY_PICTURE`: unplug the phone and plug it in again;
   - you changed anything else: reboot the NAC with the phone unplugged.

Change one thing at a time, and begin with the margins (`PICTURE`). When the marker and the cards are in the right place, the cuts are easier to fit.

**Without an editor** you can change a line with a command, then go on with steps 2 to 4. One number in `PICTURE`:

```
sed -i /^PICTURE=/s/inset_bottom=[0-9]*/inset_bottom=60/ /opt/nac-unchained/features/06-aa-cluster-map/config
```

Switch a cut on or change its numbers:

```
sed -i s/^#*CROP_WINDOW=.*/CROP_WINDOW=200,138,400,284/ /opt/nac-unchained/features/06-aa-cluster-map/config
```

## How the maps are set

There are three maps, all set in the same way:

| In the name | Map | When you see it | Its place on a 3008 |
|---|---|---|---|
| `FULL` | the full map | the navigation view: the map between the dials | 800×354 |
| `WINDOW` | the small map | the personal view: the map in the right window | 366×260 |
| `POPUP` | the pop-up map | a view without a map: the window that comes up before a maneuver | 366×300 |

<img src="images/maps-steps.webp" width="100%" alt="Three steps: the margins for the phone, a cut for each map, the place on the cluster">

1. **`PICTURE` and `CARPLAY_PICTURE`: the margins.** The phone draws one picture, 800×480, for all three maps. These lines tell it how much room to keep free at the edges. It puts neither the car marker nor its cards there. The map itself is drawn everywhere.
2. **`CROP_…`: the cut.** Our program cuts a part out of that picture for each map.
3. **`SIZE_…`: the place on the cluster.** The cut is made smaller or larger until it fits. It is never stretched, so a dark strip stays where the shapes differ.

### The lines for the maps

| Line | For | What to write | Default |
|---|---|---|---|
| `PICTURE` | Android Auto | words `name=number`, the whole line in quotes | `inset_top=0 inset_bottom=8 inset_left=162 inset_right=162 density=130 theme=2` |
| `CARPLAY_PICTURE` | iPhone | the same, with the four `inset_…` words | `inset_top=80 inset_bottom=4 inset_left=0 inset_right=0` |
| `CROP_FULL`, `CROP_WINDOW`, `CROP_POPUP` | Android Auto | `X,Y,WIDTH,HEIGHT` or `auto` | off: worked out by the program |
| `CARPLAY_CROP_FULL`, `CARPLAY_CROP_WINDOW`, `CARPLAY_CROP_POPUP` | iPhone | the same | off: worked out by the program |
| `CROP_FULL_ROUTE`, `CROP_WINDOW_ROUTE` | Android Auto | the same: the cut while the phone navigates | off: one cut all the time |
| `CARPLAY_CROP_FULL_ROUTE`, `CARPLAY_CROP_WINDOW_ROUTE` | iPhone | the same | off: one cut all the time |
| `SIZE_FULL`, `SIZE_WINDOW`, `SIZE_POPUP` | both | `WIDTH,HEIGHT` or `auto`; `SIZE_POPUP` also `0`: no map there | `auto`: the installer writes the numbers of your car |

These are the common settings. In the bases for the six cars the cuts are switched on, with fitted numbers. The rest of the `config` is in [Other settings](#other-settings).

### Step 1: words in `PICTURE` and `CARPLAY_PICTURE`

| Word | Numbers | What it does |
|---|---|---|
| `inset_top`, `inset_bottom` | 0 to 464 | so many rows free at the top, at the bottom |
| `inset_left`, `inset_right` | 0 to 784 | so many columns free on the left, on the right |
| `density`, Android Auto only | 60 to 640 | the size of everything the app draws: a larger number means larger text and less map |
| `theme`, Android Auto only | 0, 1, 2 | `0` as the phone decides, `1` light, `2` dark |
| `height_margin`, `width_margin`, Android Auto only | 0 to 464, 0 to 784 | the phone draws only in the middle of the picture. The insets then count from the edges of that part |
| `pw`, `ph`, iPhone only | 10 to 1000 | the width and the height of the screen in millimetres, as the iPhone is told. Without these words: 196 and 118. Whether they change the map is not known. They are in the base for the 2008, because the owner of such a car used them |

- **Where the marker goes.** Google Maps and Waze put it in the middle between the left and the right margin. The lower margin moves the marker and the arrival card up. Where exactly a card stands is up to the app.
- **The layout depends on the width.** The apps look at the room left between the side margins: (800 − `inset_left` − `inset_right`) × 160 / `density`. By default this is 586. From about 640, Google Maps moves its big card to the right. From about 1100, Waze puts both cards on the right.
- **iPhone.** It takes neither `density` nor `theme`. Its side margins do not move the marker: Google Maps puts it at column 400 without a route, Google Maps and Waze at column 565 with one.
- **An empty `CARPLAY_PICTURE=""`** means: stay inside the cut of the full map.
- A line with an unknown word or a number out of range is refused as a whole, and the command says so. Without `PICTURE` the phone draws its picture without margins.

### Step 2: numbers in `CROP_…`

`X` is how many columns to skip on the left, `Y` how many rows at the top, then the width and the height of the cut. For example, `CROP_WINDOW=120,80,560,342` takes columns 120 to 679 and rows 80 to 421.

- `X` and the width are multiples of 8, `Y` and the height are even. At least 16×16.
- Everything lies inside the picture: `X` + width up to 800, `Y` + height up to 480.
- **To have the marker in the middle of the map:** `X` = 400 − width / 2. 400 is the column of the marker when the left and the right margin are equal.
- **To have no dark strips:** height = width × height of the place / width of the place.
- **To keep the marker from disappearing at the bottom:** `Y` + height is about 422 or more.
- The numbers next to a switched-off line in the `config` are those of a 3008. `--status` shows the ones that your car uses.

**A second cut while there is a route.** The apps show the arrival card at the bottom only with a route. Without one, Google Maps puts its car marker in that very place. One cut has to suit both, two cuts need not:

| Line | Used | What should be visible |
|---|---|---|
| `CROP_FULL`, `CROP_WINDOW` | without a route | the whole marker |
| `CROP_FULL_ROUTE`, `CROP_WINDOW_ROUTE` | while the phone navigates | the map down to the arrival card, but not the card |

- It switches by itself: at once with the first maneuver, and 3 seconds after the end of the route.
- With two cuts of the same size the map slides smoothly from one to the other.
- The pop-up map has no such line: its window comes up only with a route.
- The NAC learns about the route from the maneuvers, so they must be on: `TURNS=17` or `15`, `CARPLAY_TURNS=1` (the default). Android Auto tells them with Google Maps and Waze. An iPhone tells them on a cable, and over the hotspot with feature 02 of this fork: Apple Maps always, Google Maps mostly, Waze never (over the hotspot feature 02 reports the route of Waze too). Where there are no maneuvers, the first cut is used all the time.

### Step 3: numbers in `SIZE_…`

From `160,120` to `800,480`: the full size of the place that the cluster has for this map. You do not have to work anything out. The installer reads the numbers from the NAC and writes them in place of `auto`.

- A number of your own stays, also when you install again.
- You changed the calibration of the NAC? Run `install.sh` again: it replaces the numbers that it wrote itself.
- The installer says that the sizes are not read? Usually the NAC was still starting: run `install.sh` again. Until then the maps are drawn as on a 3008.
- `SIZE_…` changes nothing in the cluster. It only tells our program how much room there is.
- The NAC names the sizes of the cluster that its calibration is made for. If yours comes from another car, write its size yourself:

| Car | Full map | Small map | Pop-up map |
|---|---|---|---|
| 3008, 5008 (both versions), Opel Grandland X | 800×354 | 366×260 | 366×300 |
| 508 (2018 on), Berlingo K9, C4 Cactus, DS3 | 800×314 | 366×260 | 366×300 |
| C5 Aircross, first calibration | 800×333 | 283×291 | 293×291 |
| C5 Aircross, newer calibration | 800×254 | 296×233 | 253×260 |
| C4 Picasso second generation, 2008 first generation | 768×400 | 384×400 | 384×400 |
| 208 first generation | 800×480 | 384×400 | 384×400 |
| 2008, e-2008, 208, e-208 second generation | 800×480 | 800×480 | 800×480 |
| DS7, DS9 | 800×480 | 344×343 | 344×343 |
| Opel Grandland (without the X) | 800×319 | 420×318 | 800×480 |
| Opel Mokka-e | 800×319 | 420×208 | 800×480 |
| Rifter | 800×480 | 366×260 | 800×480 |

These are the numbers of the factory calibrations.

## Other settings

The rest of the `config`. Most cars need no change here. After a change run `feature-apply.sh` as [above](#how-to-change-a-setting) and reboot the NAC with the phone unplugged. If a number is wrong, the command says so and tells what is used instead.

**What is shown on the cluster**

| Line | Default | What it does |
|---|---|---|
| `CARPLAY` | `1` | the map from an iPhone. `0`: no such map. The maneuvers from an iPhone have their own line, `CARPLAY_TURNS` |
| `TURNS` | `17` | the maneuvers from Android Auto. `17`: the arrow, the distance and the road, with Google Maps also the lanes and the arrival time. `15`: only the arrow, the distance and the road. `0`: none |
| `CARPLAY_TURNS` | `1` | the maneuvers from an iPhone on a cable. `0`: none |
| `HIDE_UNMAPPED` | `1` | hides the words "Area not mapped" while the phone's map is on the cluster. `0`: they stay |
| `ONLY_OFF_SCREEN` | `0` | `0`: the map is on the cluster all the time. `1`: only while Android Auto is not on the main screen. This is for Android Auto alone: with an iPhone leave `0`, or its map may not appear at all |

**How the iPhone sends its picture**

| Line | Default | Numbers | What it does |
|---|---|---|---|
| `CARPLAY_CLUSTER_FPS` | `15` | 1 to 60 | pictures a second for the map on the cluster, at most. More is smoother, but when the NAC cannot keep up, the map falls behind the iPhone |
| `CARPLAY_MAIN_FPS` | `25` | 1 to 60 or `0` | the same for CarPlay on the main screen. `0`: 30, as from the factory |
| `CARPLAY_CLUSTER_WINDOW` | `2` | 1 to 32 or `0` | how many pictures for the cluster may wait in the NAC. The rest wait in the iPhone. `0`: no limit |
| `CARPLAY_CLUSTER_TCP_KB` | `32` | 16 to 4096 or `0` | how many kilobytes of these pictures the NAC takes in advance. `0`: the NAC decides |
| `CARPLAY_CLUSTER_CATCHUP_MS` | `700` | 200 to 10000 or `0` | when the map is more than this many milliseconds behind for a second, the NAC asks the iPhone for a fresh picture, and the map jumps ahead once. `0`: never |

The last three keep the map close to the iPhone while the NAC is busy or hot. There is usually no reason to change them.

**For tests**

| Line | Default | What it does |
|---|---|---|
| `CLUSTER_PICTURE` | `1` | `0`: the phone is not asked for a map at all. `2`: it sends the map, but nothing is drawn. With both there are no maneuvers either, and nothing from an iPhone. This helps to find out what causes a fault |
| `START_PAUSE` | `10` | how many seconds the display program waits when the NAC starts. Do not make it smaller: in that time the NAC sets up the picture of the cluster |
| `CARPLAY_TURNS_DELAY_MS` | `8000` | how many milliseconds after the start of CarPlay the iPhone is asked for its route, 0 to 30000. Its maneuvers do not come earlier |
| `EXTRA` | empty | more options for the display program. Before v2.0 the pop-up map was switched on here, now this is `SIZE_POPUP` |
| `CONFIG_VERSION` | `3` | tells the scripts which lines to expect. Leave it as it is |

To switch the whole feature off without removing it, use the file `DISABLED`: see the [main README](../README.md#where-things-live-on-the-nac).

## Examples

Where no car is named, it is a 3008. The results were calculated by the display program itself; not all of them have been seen on a cluster.

### 1. The car marker or the arrival card is hidden at the bottom

On some clusters the lower part of the map is covered, for example by the odometer. Keep more room free at the bottom:

```
PICTURE="inset_top=0 inset_bottom=60 inset_left=162 inset_right=162 density=130 theme=2"
```

It was 8 and is 60 now: the marker and the arrival card move up. Owners of a 508 took 60 for Google Maps and 100 for Waze, the owner of a Corsa F took 80.

The same for an iPhone, in its own line:

```
CARPLAY_PICTURE="inset_top=80 inset_bottom=60 inset_left=0 inset_right=0"
```

<img src="images/maps-insets.webp" width="100%" alt="How the margins move the marker and the cards">

### 2. The car marker further to the left or right

```
PICTURE="inset_top=0 inset_bottom=8 inset_left=100 inset_right=224 density=130 theme=2"
CROP_WINDOW=56,80,560,342
CROP_POPUP=120,62,432,354
```

The marker stands in the middle between the margins: (100 + 800 − 224) / 2 = column 338, 62 further to the left than by default. The cuts of the small and the pop-up map move by the same amount (64, because `X` is a multiple of 8). The full map takes the whole width, so its cut stays.

### 3. Text too small or too large

```
PICTURE="inset_top=0 inset_bottom=8 inset_left=162 inset_right=162 density=150 theme=2"
```

150 instead of 130: everything the app draws is 1.15 times larger. A smaller number gives smaller text and more map. With the default side margins do not go below 120, or Google Maps changes to the layout with the big card on the right.

An iPhone has no such number. There a nearer cut makes everything larger (example 4), in the `CARPLAY_CROP_…` lines.

### 4. The small map: nearer, farther or without dark strips

| You want | Line | What you get |
|---|---|---|
| as it is | `#CROP_WINDOW=120,80,560,342` | 360×220, with 20 dark rows above and below |
| nearer | `CROP_WINDOW=200,138,400,284` | 360×256, everything 1.4 times larger |
| even nearer | `CROP_WINDOW=240,194,320,228` | 360×256, everything 1.75 times larger |
| no dark strips | `CROP_WINDOW=120,80,560,396` | 360×254, the same scale, the arrival card is visible too |
| farther | `CROP_WINDOW=64,0,672,478` | 360×256, everything 1.2 times smaller; the app's own maneuver card appears at the top |

<img src="images/maps-window-crop.webp" width="100%" alt="Four cuts of the small map and what comes of them">

**To work out your own.** The place of the small map on a 3008 is 366×260. Say you want a width of 400:

- height = 400 × 260 / 366 = 284;
- `X` = 400 − 400 / 2 = 200;
- `Y` = 422 − 284 = 138, so that the lower edge stays where it was.

The same for the pop-up map (its place is 366×300): `CROP_POPUP=240,142,320,262` makes everything 1.35 times larger.

### 5. The full map without dark strips

The default cut, 800×396, is higher than the place, so it is made smaller and strips stay at the sides. A cut in the shape of the place fills it:

| Car | Line | Before | Now |
|---|---|---|---|
| 3008, 5008, Grandland X | `CROP_FULL=0,122,800,354` | 712×352 | 800×354 |
| 508, Berlingo K9, C4 Cactus, DS3 | `CROP_FULL=0,162,800,314` | 632×312 | 800×314 |
| C5 Aircross, first calibration | `CROP_FULL=0,144,800,332` | 672×332 | 800×332 |
| C5 Aircross, newer calibration | `CROP_FULL=0,222,800,254` | 512×252 | 800×254 |
| Grandland, Mokka-e | `CROP_FULL=0,158,800,318` | 648×318 | 800×318 |
| C4 Picasso, 2008 first generation | `CROP_FULL=16,80,768,400` | 768×380 | 768×400 |

The map is larger but shows less: on a 3008 the upper 42 rows are gone. The lower edge is the same, so the marker and the arrival card stay where they are. For an iPhone write the same numbers in `CARPLAY_CROP_FULL=`.

<img src="images/maps-full-crop.webp" width="100%" alt="The full map: the default cut and a cut in the shape of the place">

### 6. A cluster from another car

For example, the cluster of a C5 Aircross in another car:

```
SIZE_FULL=800,333
SIZE_WINDOW=283,291
SIZE_POPUP=293,291
```

The program works out the cuts for these sizes by itself. The sizes of other cars are in the [table above](#step-3-numbers-in-size_).

### 7. No map in the pop-up window

```
SIZE_POPUP=0
```

The window stays as the factory made it. To bring the map back, write `SIZE_POPUP=auto`.

### 8. A cluster that shows all 480 rows (Visteon, DS7)

Usually there is nothing to change: `800,480` is in the calibration of these cars, and the full map is then the phone's whole picture. For the second-generation 2008 and the Corsa F there are bases of their own.

If a Visteon cluster was put in place of another one, the NAC does not know it. Write the line yourself:

```
SIZE_FULL=800,480
```

At the top of such a map you also see the app's own maneuver card. To hide it, begin the cut at row 80:

```
CARPLAY_PICTURE=""
CROP_FULL=64,80,664,400
CARPLAY_CROP_FULL=64,80,664,400
```

The map is then 1.2 times larger and still fills all 480 rows.

### 9. The same margins for CarPlay as for Android Auto

Copy the four insets from `PICTURE`:

```
CARPLAY_PICTURE="inset_top=0 inset_bottom=8 inset_left=162 inset_right=162"
```

Exactly these margins have not been tried with an iPhone yet. Two owners of cars with a Visteon cluster were happy with these:

```
CARPLAY_PICTURE="inset_top=60 inset_bottom=60 inset_left=160 inset_right=160"
```

### 10. A cut for the iPhone only

```
CARPLAY_CROP_WINDOW=200,138,400,284
```

The small map is nearer with the iPhone and stays as it was with Android Auto. `--status` then shows two lines for this map: first Android Auto, then the iPhone.

### 11. Two cuts: with a route and without

On a 3008 or 5008 from before the facelift the lower line with the odometer is higher: at row 313, not 354. With one cut, either the marker of Google Maps disappears under it or the arrival card of Waze looks out above it. With two cuts you see only what you need:

```
PICTURE="inset_top=0 inset_bottom=0 inset_left=162 inset_right=162 density=120 theme=2"
CROP_FULL=0,122,800,354
CROP_FULL_ROUTE=0,112,800,354
```

<img src="images/maps-route.webp" width="100%" alt="The cluster of a 3008 from before the facelift: with two cuts and with one">

**For your own cluster** find the row from which the picture is covered, and subtract it from the first row of the arrival card. Here: 425 − 313 = 112. This is the largest `Y` for `CROP_FULL_ROUTE`. Without a route take about 10 more, but not much more: when a route starts, the card is drawn first and only then the map slides into place.

With another `density` the card and the marker stand on other rows. With 130, for example, the card of Waze begins at row 416.

**For an iPhone** there are the same two lines, `CARPLAY_CROP_FULL` and `CARPLAY_CROP_FULL_ROUTE`. On this cluster the same 122 and 112 fit. The small and the pop-up map are taken further to the right, because with a route Google Maps and Waze put the marker at column 565:

```
CARPLAY_CROP_WINDOW=240,152,560,328
CARPLAY_CROP_POPUP=344,92,432,354
```

All this is already in the base `CIROCCO-3008`.

### 12. CarPlay through a wireless adapter

For the map on the cluster the iPhone draws a second screen. Some wireless adapters can pass on only one. CarPlay is then small in the middle of the main screen, or it does not start at all. Switch the map from the iPhone off:

```
sed -i s/^CARPLAY=.*/CARPLAY=0/ /opt/nac-unchained/features/06-aa-cluster-map/config
sh /opt/nac-unchained/features/06-aa-cluster-map/feature-apply.sh
reboot
```

CarPlay is then as large as before, only without its map on the cluster. The map from Android Auto stays. If your adapter shows both screens, leave `CARPLAY=1`.

### 13. Back to how it was

- One line: put a `#` in front of a cut, or write `auto` in `CROP_…`, `CARPLAY_CROP_…` or `SIZE_…`.
- The whole file: install the base of your car again. If there is none, use `--reset`:

  ```
  sh 06_AA_Proxy_Cluster_Map/install.sh --reset
  ```

  In both cases your `config` stays next to the new one as `config.before-base`.

## Old names and new ones

**Your old `config` goes on working.** If you had fitted the picture by hand, every map stays exactly where it was, on any car. If you had not, the maps now take the sizes of your cluster; on a 3008 the picture is the same.

**To move to the new lines,** install the base of your car, or use `--reset` if there is none. Then carry your numbers over from `config.before-base`:

| Before | Now |
|---|---|
| `SRC_FULL=0,62,800,354` | `CROP_FULL=0,62,800,354` and `CARPLAY_CROP_FULL=0,62,800,354` |
| `SRC_WINDOW=120,80,560,342` | `CROP_WINDOW=120,80,560,342` and `CARPLAY_CROP_WINDOW=120,80,560,342` |
| `FULL_HEIGHT=480` and `SRC_FULL=0,0,800,480` | `SIZE_FULL=800,480`, `CROP_FULL=0,0,800,480` and `CARPLAY_CROP_FULL=0,0,800,480` |
| `EXTRA="--popup --src-popup 184,62,432,354"` | `SIZE_POPUP=auto`, `CROP_POPUP=184,62,432,354` and `CARPLAY_CROP_POPUP=184,62,432,354` |
| `EXTRA=""`, without `--popup` | `SIZE_POPUP=0` |
| `CARPLAY_PICTURE="sx=160 sy=60 sw=480 sh=360"` | `CARPLAY_PICTURE="inset_top=60 inset_bottom=60 inset_left=160 inset_right=160"` |

`sx`, `sy`, `sw` and `sh` named the part that is left, not the margins. So `inset_left` = `sx`, `inset_top` = `sy`, `inset_right` = 800 − `sx` − `sw`, `inset_bottom` = 480 − `sy` − `sh`. Do not mix both kinds in one line.

An old line copied into the new `config` works too, for both phones. If the new line for the same thing has numbers of its own, the new one is used.

**Going back to release v1.6 or older:** copy your `config` to another folder first. The older 06 does not know the new lines and writes its own settings over yours, without a copy.

06 replaces the older [04 — Cluster Nav From Phone](../04_Cluster_Nav_From_Phone). The two are never installed together.
