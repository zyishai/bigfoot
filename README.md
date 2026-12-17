<img src="docs/icon.svg" width="128" alt="Bigfoot icon">

# Bigfoot

Find out which app is eating your Mac's memory, and get notified when one takes too much.

**[Download for Mac](https://github.com/zyishai/bigfoot/releases/latest/download/Bigfoot.zip)** · Free and open source · macOS 14 or later

<img src="docs/panel.png" width="350" alt="Bigfoot panel. Safari is marked as over the 25% limit and opened to show which sites use the most memory. Xcode, Photos, Terminal and Mail follow.">

> Caught a memory hog? [Share what you found](https://github.com/zyishai/bigfoot/discussions/2), and leave a ⭐ to help more people spot Bigfoot.

## Features

- **The whole app, not just part of it.** Browser tabs, background processes and compressed memory all count toward the app they belong to.
- **What's inside each app.** Open an app in the list to see where its memory goes, such as web pages, extensions, graphics or the scripts it runs.
- **Which site is to blame.** Turn on **Show Safari site names** to see how much memory each site uses, in the panel and in saved snapshots.
- **Your limit.** Choose any level from 5% to 90% of your Mac's memory.
- **Alerts that don't nag.** You get one alert when an app goes over your limit. You get another only if it drops back under and goes over again, and never within an hour of the last one.
- **A quick look any time.** Click the menu bar icon to see the top apps right now. Show 3 to 10 of them.
- **A record of what happened.** When an app goes over your limit or your Mac runs low on memory, Bigfoot saves the details so you can look into it later. Click **Save Snapshot** to save them yourself at any time.
- **Private.** Bigfoot never connects to the internet. Nothing leaves your Mac.

Memory is checked every 10 minutes, when your Mac runs low on memory, and each time you open the panel.

## Install

1. [Download Bigfoot](https://github.com/zyishai/bigfoot/releases/latest/download/Bigfoot.zip) and open the zip file.
2. Drag **Bigfoot** to your Applications folder and open it.
3. Allow notifications when your Mac asks.

Or install it with [Homebrew](https://brew.sh):

```bash
brew install --cask zyishai/tap/bigfoot
```

To get new versions later, run `brew upgrade --cask bigfoot`.

Turn on **Open at login** in the panel if you want it to start with your Mac.

To remove it, turn off **Open at login**, click **Quit**, and move the app to the Trash. If you used Homebrew, run `brew uninstall --cask bigfoot` instead of moving it to the Trash.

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
- **Keeping records.** Each record is a CSV file that opens in Numbers and lists every process with its size, start time and process ID, so you can follow one process across several files. Only script names are included, because other command details can contain passwords.
- **Naming sites.** This is off until you turn it on, and macOS then asks for your permission to let Bigfoot read Safari's tabs. Bigfoot keeps only the site's name, such as `youtube.com`, never the full address. Names can include sites open in private windows, so check a snapshot before you share it.

Records are saved in `~/Library/Application Support/Bigfoot/Snapshots` with every check while the problem lasts. Bigfoot keeps the newest 200, about 30 MB, and never removes snapshots you save yourself.

Run the tests with `swift test`.

## Compatibility

- **Mac and macOS versions.** Bigfoot is built for macOS 14 and later, on Apple silicon and Intel Macs. It's tested on macOS 26 with Apple silicon.
- **Future macOS updates.** Matching browser tabs to their browser uses a macOS function that Apple doesn't document. If an update removes it, the footprint in the menu bar fades until Bigfoot is updated.
- **Site names.** Available for Safari only. They use a Safari feature that Apple doesn't document, so a future Safari update could stop them from showing.

Found a problem or have a suggestion? Please [open an issue](https://github.com/zyishai/bigfoot/issues/new/choose). For questions and everything else, [start a discussion](https://github.com/zyishai/bigfoot/discussions).

## License

[MIT](LICENSE)
