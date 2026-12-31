#!/usr/bin/env bash
# Publishes content.json to an unlisted gist and stores its address in project.yml.
set -euo pipefail
cd "$(dirname "$0")"
command -v gh >/dev/null || { echo "Missing: gh. Install it with: sudo apt install gh"; exit 1; }
gh auth status >/dev/null 2>&1 || gh auth login -h github.com -p https -w -s gist,workflow
python3 tools/build_content.py
body() { python3 -c 'import json;print(json.dumps({"description":"GlowUp content","public":False,"files":{"content.json":{"content":open("App/Resources/content.json",encoding="utf-8").read()}}}))'; }
if [ -f .gist-id ]; then
  body | python3 -c 'import json,sys;d=json.load(sys.stdin);d.pop("public");print(json.dumps(d))' | gh api -X PATCH "gists/$(cat .gist-id)" --input - -q .id >/dev/null
else
  body | gh api -X POST gists --input - -q .id > .gist-id.tmp && mv .gist-id.tmp .gist-id
fi
URL="https://gist.githubusercontent.com/$(gh api user -q .login)/$(cat .gist-id)/raw/content.json"
sed -i "s|GLOWUP_CONTENT_URL: .*|GLOWUP_CONTENT_URL: \"$URL\"|" project.yml
echo "Published. Address: $URL"
