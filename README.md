# BatteryLevelIcon

Your Bluetooth headset's battery level, always visible in the Mac menu bar.

![The icon at 100%, 50%, 20% and disconnected, on light and dark menu bars](docs/menu-bar.png)

- Shows the battery percentage beside a headphones icon
- Turns red at 20% or below
- Notifies you when the battery is low (10% by default; change it or turn it off under **Low Battery Alert** in the menu)
- Dims and shows a warning sign when no headset is connected
- Can open at login
- Makes no network connections and needs no Bluetooth permission (macOS asks once whether to allow its notifications)

The app shows any headset whose battery level macOS reports, though only the soundcore Q20i has been tested.

## Install

Requires macOS 13 or later, on Apple silicon or Intel. Tested on macOS 14 with Apple silicon.

1. Open the `.dmg` and drag **BatteryLevelIcon** to **Applications**.
2. Open the app. The app isn't notarised by Apple, so macOS blocks it the first time.
3. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

To start it automatically, click the icon and choose **Open at Login**.

## Build from source

You need Xcode or the Command Line Tools (`xcode-select --install`) with Swift 6 or later.

```bash
scripts/test.sh       # run the unit tests
scripts/build-app.sh  # build dist/BatteryLevelIcon.app
scripts/make-dmg.sh   # build the app and package it as a .dmg
```

To sign with your own Developer ID, set `SIGN_IDENTITY` before running the scripts.

After changing the icon, update the picture above:

```bash
swift run BatteryLevelIcon --export-preview docs/menu-bar.png
```

## How it works

macOS already collects battery levels from Bluetooth accessories. The app reads that list, the same one `pmset -g accps` prints, and updates when macOS announces a change.

The function that returns the list, `IOPSCopyPowerSourcesByType`, isn't part of Apple's documented API. A future version of macOS could change it, in which case the app would show no headset connected.

## Troubleshooting

**The app says no headset is connected, but mine is.** Run `pmset -g accps`. If your headset isn't listed, it isn't reporting its battery level to macOS, and the app can't show it.

**The level changes in big steps.** Many headsets only report their battery in steps of about 10%.

## Licence

[MIT](LICENSE). This project is not affiliated with Anker or soundcore.
