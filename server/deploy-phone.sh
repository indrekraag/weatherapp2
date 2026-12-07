#!/bin/sh
# Publish the phone app to the VPS (https://ilm.indrekraag.ee/<secret>/).
# Run on the Mac:  cd ~/wa2 && sh server/deploy-phone.sh
# Bump APP_VERSION / APP_BUILT in index.html first (see CLAUDE.md).
#
# Copies only what the page loads at runtime: the page, its service worker,
# the manifest and the six icons the page and manifest name. The data files
# (emhi.json, nps.json) are not ours to copy — the VPS cron writes them to
# /var/www/ilm/data/, which nginx serves at <secret>/data/.
# The full address is in .phone-url (untracked; never commit it).
set -e
cd "$(dirname "$0")/.."
HOST=root@77.42.127.225
DEST=/var/www/ilm/phone/
ICONS="apple-touch-icon.png favicon-16.png favicon-32.png icon-192.png icon-512.png icon-512-maskable.png"

ssh "$HOST" "install -d -m 755 ${DEST}icons"
rsync -az index.html sw.js manifest.json "$HOST:$DEST"
(cd icons && rsync -az $ICONS "$HOST:${DEST}icons/")
ssh "$HOST" "cd $DEST && chown -R root:root . && chmod 755 . icons && chmod 644 index.html sw.js manifest.json && cd icons && chmod 644 $ICONS"

grep -o "var APP_VERSION = '[^']*'\|var APP_BUILT   = '[^']*'" index.html
if [ -r .phone-url ]; then
  url=$(cat .phone-url)
  code=$(curl -s -o /dev/null -m 15 -w '%{http_code}' "$url")
  echo "phone address answers: $code"
  live=$(curl -s -m 15 "$url" | grep -o "var APP_VERSION = '[^']*'" || true)
  echo "served: $live"
fi
