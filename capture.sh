#!/usr/bin/env bash
set -Eeuo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to a directory outside the project.}"
RUNTIME_DIR="${RUNTIME_DIR:-/home/runner/work/_temp/omgithub-runtime}"
CAPTURE_DIR="$(mkdir -p "$CAPTURE_DIR" && cd "$CAPTURE_DIR" && pwd)"
case "$CAPTURE_DIR/" in "$PROJECT_DIR/"*) echo 'CAPTURE_DIR must be outside PROJECT_DIR.' >&2; exit 1 ;; esac
[[ "$CAPTURE_URL" =~ ^https?:// ]] || { echo 'CAPTURE_URL must be an absolute HTTP(S) URL.' >&2; exit 1; }
[[ -f "$RUNTIME_DIR/scripts/default-capture.mjs" ]] || { echo "Capture runtime not found: $RUNTIME_DIR/scripts/default-capture.mjs" >&2; exit 75; }
run_timed() { /usr/bin/time -p "$@"; }
run_timed node -e 'const fs=require("node:fs");const p=require("node:path");const root=p.join(process.env.HOME,".local/share/omgithub-playwright");if(!fs.existsSync(p.join(root,process.platform==="darwin"?"metal.json":"linux.json"))||!fs.existsSync(p.join(root,"node_modules/playwright")))process.exit(75)' || { code=$?; if [[ $code -eq 75 ]]; then echo 'Playwright browser setup is unavailable.' >&2; exit 75; else exit "$code"; fi; }
export CAPTURE_STRICT=1
run_timed node "$RUNTIME_DIR/scripts/default-capture.mjs"
[[ -s "$CAPTURE_DIR/final-desktop.png" && -s "$CAPTURE_DIR/final-mobile.png" ]] || { echo 'Capture did not produce both rendered screenshots.' >&2; exit 1; }
