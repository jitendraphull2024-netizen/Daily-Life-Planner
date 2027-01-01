#!/usr/bin/env bash
# Puts the latest build on your own web space over FTP, so the iPhone can install it from there.
#   ./upload-ftp.sh ftp://ftp.example.com/public_html/glowup https://example.com/glowup
# Login comes from ~/.netrc (machine ftp.example.com login NAME password SECRET), never from this script.
set -euo pipefail
cd "$(dirname "$0")"
[ $# -eq 2 ] || { sed -n '2,4p' "$0"; exit 1; }
FTP="${1%/}"; WEB="${2%/}"
case "$WEB" in https://*) ;; *) echo "The web address must start with https://. iPhones refuse plain http."; exit 1;; esac
git fetch -q origin +glowup-output:refs/remotes/origin/glowup-output
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git archive origin/glowup-output GlowUp.ipa icon.png apps.json | tar -x -C "$T"
read -r VER BUILD < <(python3 -c 'import json,sys;v=json.load(open(sys.argv[1]))["apps"][0]["versions"][0];print(v["version"],v["buildVersion"])' "$T/apps.json")
python3 tools/make_source.py "$T/GlowUp.ipa" "$WEB" "$VER" "$BUILD" "$T/apps.json"
cp App/Resources/content.json "$T/"
for f in GlowUp.ipa icon.png content.json apps.json; do echo "Uploading $f"; curl -fsS --netrc --ssl-reqd --ftp-create-dirs -T "$T/$f" "$FTP/$f"; done
echo "Done. In SideStore add this source: $WEB/apps.json"
echo "For content, use this address in the app: $WEB/content.json"
