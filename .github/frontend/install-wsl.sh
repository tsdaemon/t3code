#!/usr/bin/env bash
# Run in WSL using the repository owner's GitHub CLI session.
set -euo pipefail
[[ $# == 0 || ($# == 1 && $1 == --force) ]] || { echo "Usage: $0 [--force]" >&2; exit 2; }
repo=tsdaemon/t3code
powershell=/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
desktop_info() {
  # shellcheck disable=SC2016 # PowerShell expands these variables.
  "$powershell" -NoProfile -NonInteractive -Command '
    $ErrorActionPreference = "Stop"
    $env:LOCALAPPDATA
    (Get-Item -LiteralPath "$env:LOCALAPPDATA\Programs\t3code\T3 Code (Beta).exe").VersionInfo.FileVersion
  ' | tr -d '\r'
}
info=$(desktop_info)
version=$(tail -1 <<< "$info")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Cannot identify a stable Windows desktop version." >&2
  exit 1
}
tag="v$version"
root="$(wslpath -u "$(head -1 <<< "$info")")/PersonalFrontend"
dest="$root/dist"
mkdir -p "$root"
exec 9>"$root/install.lock"
flock -n 9 || { echo "Another update is in progress." >&2; exit 1; }

# A separate launcher leaves the default shortcuts and the running desktop alone.
write_launcher() {
  local installer distro account
  installer=$(realpath "${BASH_SOURCE[0]}")
  distro=$(wslpath -w "$installer" | cut -d"\\" -f4)
  account=$(id -un)
  # wsl.exe treats quotes around --distribution and --user as literal characters.
  # Accept only simple names for those two arguments and quote the script path.
  if [[ ! $distro =~ ^[a-zA-Z0-9._-]+$ || ! $account =~ ^[a-zA-Z0-9._-]+$ ||
        ! $installer =~ ^/[a-zA-Z0-9/._\ -]+$ ]]; then
    echo "Cannot generate a launcher for this checkout. Run the installer manually." >&2
    return 0
  fi
  {
    printf '%s\r\n' '@echo off' 'setlocal' 'call :update' \
      'if errorlevel 1 (' '  echo Update failed. Retrying once...' '  call :update' ')' \
      'if /I "%~1"=="--update-only" exit /b %ERRORLEVEL%' \
      'if errorlevel 1 (' '  echo Update failed. You can still use the official shortcut.' \
      '  pause' '  exit /b 1' ')' 'start "" "%LOCALAPPDATA%\Programs\t3code\T3 Code (Beta).exe"' \
      'exit /b' ':update'
    printf '"%%SystemRoot%%\System32\wsl.exe" --distribution %s --user %s --exec bash "%s"\r\n' \
      "$distro" "$account" "$installer"
    printf '%s\r\n' 'exit /b %ERRORLEVEL%'
  } > "$root/Start.new"
  if cmp -s "$root/Start.new" "$root/Start.cmd"; then
    rm "$root/Start.new"
  else
    mv "$root/Start.new" "$root/Start.cmd"
  fi
}

# A draft is visible to the maintainer. Pick only completed assets for this desktop.
name="frontend-$tag.zip"
asset=$(gh api --paginate "repos/$repo/releases?per_page=100" |
  jq -sr --arg name "$name" --arg prefix "frontend-$tag-" '
    [ .[][] | select(.draft and (.tag_name | startswith($prefix))) | .assets[]
      | select(.name == $name and .state == "uploaded" and .digest != null) ]
    | max_by(.id) | if . then [.id, .digest] | @tsv else empty end')
if [[ ! $asset ]]; then
  echo "No personal build for $tag. Check access and https://github.com/$repo/actions/workflows/frontend.yml" >&2
  exit 1
fi
read -r id digest <<< "$asset"
[[ $id =~ ^[0-9]+$ && $digest =~ ^sha256:[a-f0-9]{64}$ ]]
if [[ ${1:-} != --force && -s "$dest/index.html" && $(cat "$root/installed" 2>/dev/null) == "$tag $digest" ]]; then
  write_launcher
  echo "Already installed $tag in $(wslpath -w "$dest")"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
gh api -H 'Accept: application/octet-stream' "repos/$repo/releases/assets/$id" > "$tmp/frontend.zip"
printf '%s  %s\n' "${digest#sha256:}" "$tmp/frontend.zip" | sha256sum --check --status
unzip -q "$tmp/frontend.zip" -d "$tmp/site"
[[ -s "$tmp/site/index.html" && $(cat "$tmp/site/desktop-version.txt") == "$tag" ]]
[[ -z $(find "$tmp/site" -type l -print -quit) ]]
# The desktop watches index.html. Publish it last, retaining old chunks for open tabs.
mkdir -p "$dest"
mv "$tmp/site/index.html" "$tmp/index.html"
cp -R "$tmp/site/." "$dest/"
cp "$tmp/index.html" "$root/index.new"
[[ $(desktop_info | tail -1) == "$version" ]] || {
  echo "Desktop updated during download. Run the installer again." >&2
  exit 1
}
mv -f "$root/index.new" "$dest/index.html"
printf '%s %s\n' "$tag" "$digest" > "$root/installed"
write_launcher
echo "Installed $tag in $(wslpath -w "$dest")"
