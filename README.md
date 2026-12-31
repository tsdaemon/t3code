# Personal desktop frontend

An unofficial, personal fork of [T3 Code](https://github.com/pingdotgg/t3code).
This project is independent of T3 Tools, Inc. Use the official desktop app and servers.

In chat, right-click an HTML file and choose **Open in system browser**, or
Ctrl-click it (Cmd-click on macOS). The client opens a temporary signed URL
from the connected environment. Treat that URL as private. Ordinary clicks,
the editor command, and the integrated browser remain available.

## Use on Windows with WSL

1. Sign in to GitHub CLI in WSL with write access to the fork. Run
   `bash .github/frontend/install-wsl.sh` from this checkout. The installer
   checks the desktop version and the download's SHA-256 before updating any files.
2. Save drafts. Press **Alt** in the desktop app, select **View → Use Custom Frontend…**
   and choose the folder printed by the installer. Choose **Trust and Use** only
   after reviewing the code. A custom frontend has access to chats and connected machines.
3. Use `%LOCALAPPDATA%\PersonalFrontend\Start.cmd` to check for a matching build
   before starting the desktop app. This optional launcher uses the WSL checkout
   and GitHub CLI. You can pin a shortcut or run the installer manually after each
   desktop update. Run the installer with `--force` to repair an incomplete copy.

The app remembers the folder. **View → Restore Bundled Frontend** switches
back at any time. Existing app shortcuts and desktop updates stay unchanged.

## Stable updates

[Desktop frontend](https://github.com/tsdaemon/t3code/actions/workflows/frontend.yml) checks the latest stable
upstream release every six hours. The `frontend` branch tracks the version in
[the base file](.github/frontend/base). The workflow reapplies the web changes,
checks them in Chromium, and builds the frontend with the matching version.
Only then can it fast-forward the fork. A conflict or failed check leaves the previous
source and builds available. The upstream `main` branch is left alone.

Builds stay in maintainer-only [draft releases](https://github.com/tsdaemon/t3code/releases). Each archive
targets one desktop version. A push builds the current base. **Run workflow**
can update to the latest stable version or rebuild the current version with
the update box unchecked. Upstream release and deployment workflows are
excluded from this branch.

The browser action adapts [joshka's approach](https://github.com/joshka/t3code/tree/joshka/file-links-open-externally)
from [the upstream discussion](https://github.com/pingdotgg/t3code/discussions/18034).
See the [official frontend guide](docs/user/custom-frontends.md), [license](LICENSE)
and [trademark policy](TRADEMARK.md).
