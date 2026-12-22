# Zap-it

An IPTV player for Google TV, Android tablets and phones (Android 9 or newer).

> **Zap-it is only a player.** It contains no channels, streams, playlists or subscriptions, and none are offered here.
> You add your own source and are responsible for what you play. Use at your own risk.

## Install

**Phone or tablet**

1. Download the `.apk` from the [latest release](https://github.com/f-de-groot/zapit-releases/releases/latest).
2. Open it and allow your browser to install apps when Android asks.

**Google TV**

1. Install **Downloader** (by AFTVnews) from the Play Store.
2. Go to **Settings › System › About** and press **Android TV OS build** seven times.
3. Go to **Settings › Apps › Security & restrictions › Unknown sources** and switch on **Downloader**.
4. In Downloader, open `github.com/f-de-groot/zapit-releases/releases/latest` and choose the `.apk`.

Play Protect may warn you, because Zap-it is not in the Play Store. Choose **Scan app** to have Google check it first.

Then open Zap-it and add your own source: Xtream Codes or an M3U link. It is only a player, so without a source there is
nothing to watch.

## Update

From version 0.6.7: **Settings › About › Check for updates**. On an older version, install the new APK over it. Do not
uninstall first, or you lose your settings.

## Disclaimer

- Zap-it is only a player. It does not provide, host, sell or recommend any content or provider.
- The developer has no control over, and is not responsible for, the sources you add or what you watch.
- Only play content you have the rights to, and follow the laws of your country.
- Zap-it is provided "as is", without any warranty. To the extent permitted by law, the developer accepts no liability
  for any damage, loss or claim resulting from its use.

## Open source

Zap-it uses FFmpeg 7.1.5 (LGPL 2.1 or later) as separate, replaceable libraries. Source:
<https://git.ffmpeg.org/ffmpeg.git>, tag `n7.1.5`; build files: [`ffmpeg/`](ffmpeg). All licences are in the app under
**Settings › About › Open-source licences**.
