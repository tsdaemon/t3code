#!/usr/bin/env bash
# This script runs inside the disposable build container. Only ZIP bytes go to stdout.
set -euo pipefail
exec 3>&1 1>&2
export DEBIAN_FRONTEND=noninteractive T3CODE_WEB_SOURCEMAP=0
mkdir /work
cp -R /source/. /work/
cd /work
git config --global --add safe.directory /work
apt-get update -qq
apt-get install -y --no-install-recommends zip unzip libsecret-1-dev
npm install --global --no-fund --no-audit "$(node -p 'require("./package.json").packageManager')"
pnpm install --frozen-lockfile
export PATH="$PWD/node_modules/.bin:$PATH"
node apps/web/node_modules/playwright/cli.js install --with-deps --only-shell chromium
vp test run apps/web/src/components/ChatMarkdown.permissions.browser.test.tsx
vp run check:changed HEAD --compact --concurrency 1
cd apps/web
vp build
test -s dist/index.html
grep -qFl 'open-in-system-browser' dist/assets/*.js
cp ../../LICENSE dist/LICENSE
printf '%s\n' "$TAG" > dist/desktop-version.txt
cd dist
zip -q -r /tmp/site.zip .
unzip -tq /tmp/site.zip
cat /tmp/site.zip >&3
