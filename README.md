# Orpheon iOS (unofficial)

A small iPhone port of parts of **Orpheon** (formerly **Myspoti**) by kota-zo:
https://github.com/kota-zo/myspoti

Licensed under **GPL-3.0** (see `LICENSE`), like the original. If you share this app,
share its complete source under the same license and keep this credit.
This is not an official Orpheon release.

The Swift code was written in December 2026, following the behaviour of the
original's Deezer, LRCLIB and Radio Browser clients.

## What it does
- Search songs, albums and artists (Deezer public API, non-commercial use only)
- Play your own audio files in full; other catalog songs play Deezer's 30-second preview
- Live Radio (Radio Browser), with favorites
- Synced lyrics (LRCLIB)
- Background playback and lock screen controls

## Not included
Extensions, downloads, accounts, equalizer, AutoMix, casting.

## Build the IPA
1. Make a new GitHub repository and upload these files (including `.github/workflows/ios.yml`).
2. Open the Actions tab, choose "Build IPA", press "Run workflow" if it has not started.
3. Download the `Orpheon-ipa` artifact and unzip it to get `Orpheon-unsigned.ipa`.

## Install
Sign and install with Sideloadly or AltStore (needs a computer). With a free Apple ID the app
works for 7 days, then has to be refreshed.
