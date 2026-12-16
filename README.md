<img src="docs/icon.svg" width="128" alt="Bigfoot icon">

# Bigfoot

Find out which app is eating your Mac's memory, and get notified when one takes too much.

<img src="docs/panel.png" width="320" alt="Bigfoot panel. Safari is marked as over the 25% limit, followed by Xcode, Photos, WindowServer and Mail.">

## Features

- **The whole app, not just part of it.** Browser tabs, background processes and compressed memory all count toward the app they belong to.
- **Your limit.** Choose any level from 5% to 90% of your Mac's memory.
- **Alerts that don't nag.** You get one alert when an app goes over your limit. You get another only if it drops back under and goes over again, and never within an hour of the last one.
- **A quick look any time.** Click the menu bar icon to see the top apps right now. Show 3 to 10 of them.
- **Private.** Bigfoot never connects to the internet. Nothing leaves your Mac.

Memory is checked every 10 minutes, and each time you open the panel.

## Install

1. [Download Bigfoot](https://github.com/zyishai/bigfoot/releases/latest/download/Bigfoot.zip) and open the zip file.
2. Drag **Bigfoot** to your Applications folder and open it.
3. Allow notifications when your Mac asks.

Turn on **Open at login** in the panel if you want it to start with your Mac.

To remove it, turn off **Open at login**, click **Quit**, and move the app to the Trash.

### Build it yourself

You need Xcode 16 or later.

```bash
git clone https://github.com/zyishai/bigfoot.git
cd bigfoot
./build.sh
open build
```

## How it works

- **Measuring memory.** Sizes are each process's memory footprint, which includes compressed memory. macOS only lets an app read exact sizes for your own processes, so system processes come from `top`.
- **Finding the right app.** macOS starts Safari's tabs itself, so they don't look like part of Safari. Bigfoot asks macOS which app is responsible for each process, then falls back to the process that started it.
- **Limiting alerts.** Each app is tracked separately, so an alert about one app never holds back an alert about another.

Run the tests with `swift test`.

## Compatibility

- **Mac and macOS versions.** Bigfoot is built for macOS 14 and later, on Apple silicon and Intel Macs. It's tested on macOS 26 with Apple silicon.
- **Future macOS updates.** Matching browser tabs to their browser uses a macOS function that Apple doesn't document. If an update removes it, the menu bar icon turns into a question mark until Bigfoot is updated.

Found a problem or have a suggestion? Please [open an issue](https://github.com/zyishai/bigfoot/issues).

## License

[MIT](LICENSE)
