# Wuvex Homebrew Tap

Official Homebrew tap for **Wuvex** (`wuvex-server` v0.9.0).

## Install

```sh
brew install wuvex/tap/wuvex-server
# or using the short alias:
brew install wuvex/tap/server
```

Or tap once and install directly:

```sh
brew tap wuvex/tap
brew install wuvex-server
```

## Run as a background service

```sh
brew services start wuvex-server
```

Then open `http://localhost:5150`.

## Upgrade

```sh
brew upgrade wuvex-server && brew services restart wuvex-server
```

## Paths

- **Data directory** (SQLite, media cache, logs): `$(brew --prefix)/var/wuvex`
- **Optional environment overrides**: `$(brew --prefix)/etc/wuvex/wuvex.env`
