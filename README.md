<img src="docs/icon.svg" width="128" alt="Bigfoot icon">

# Bigfoot

Find out which app is eating your Mac's memory, and get notified when one takes too much.

**[Download for Mac](https://github.com/zyishai/bigfoot/releases/latest/download/Bigfoot.zip)** · Free and open source · macOS 14 or later

<img src="docs/panel.png" width="350" alt="Bigfoot panel. Safari is marked as over the 25% limit and opened to show which sites use the most memory. Xcode, Photos, Terminal and Mail follow.">

> Caught a memory hog? [Share what you found](https://github.com/zyishai/bigfoot/discussions/2), and leave a ⭐ to help more people spot Bigfoot.

## Features

- **The whole app.** Browser tabs, background processes and compressed memory all count toward the app they belong to.
- **What's inside each app.** Open an app in the list to see where its memory goes, such as web pages, extensions, graphics or the scripts it runs.
- **Which site is to blame.** Turn on **Show Safari site names** to see how much memory each site uses.
- **Your limit.** Choose how much of your Mac's memory an app can use before you're notified.
- **Alerts that don't nag.** You get one alert when an app goes over your limit, and no reminders while it stays there.
- **A quick look any time.** Click the menu bar icon to see the top apps right now.
- **A record of what happened.** When an app goes over your limit or your Mac runs low on memory, Bigfoot saves a snapshot so you can look into it later. Click **Save Snapshot** to save one yourself at any time.
- **Private.** Bigfoot never connects to the internet. Nothing leaves your Mac.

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

Run the tests with `swift test`.

## How it works

- **When it checks.** Every 10 minutes, when your Mac runs low on memory, and each time you open the panel.
- **What it saves.** Snapshots are spreadsheets you can open in Numbers. Find them in `~/Library/Application Support/Bigfoot/Snapshots`. Bigfoot keeps its newest 200, and never removes the ones you save yourself.
- **Before you share a snapshot.** It lists the apps, scripts and project folders in use on your Mac. If you turned on Safari site names, it also lists the sites you had open, including in private windows. It never includes full web addresses or the commands you typed.

## Compatibility

Bigfoot runs on macOS 14 or later, on Apple silicon and Intel Macs. It's tested on macOS 15, 26 and 27.

If the footprint in the menu bar fades after a macOS update, check for a new version of Bigfoot.

Found a problem or have a suggestion? Please [open an issue](https://github.com/zyishai/bigfoot/issues/new/choose). For questions and everything else, [start a discussion](https://github.com/zyishai/bigfoot/discussions).

## License

[MIT](LICENSE)
