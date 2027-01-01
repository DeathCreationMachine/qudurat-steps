#!/bin/bash
set -euo pipefail
if [ -f app-src/qudurat-premium-changed.zip ]; then cd app-src; else cd "$(dirname "$0")"; fi
apply_pkg() { echo "== $1"; unzip -l "$1" | head -60; rm -rf /tmp/pkg; mkdir -p /tmp/pkg; unzip -o -q "$1" -d /tmp/pkg; if [ -d /tmp/pkg/qudurat-steps ]; then cp -R /tmp/pkg/qudurat-steps/. .; else cp -R /tmp/pkg/. .; fi; }
for z in qudurat-premium-changed.zip qudurat-school-icon-prices-changed.zip qudurat-premium-mascot-all-poses-changed.zip qudurat-milky-warm-icon-changed.zip qudurat-still-music-enar-fix-changed.zip qudurat-home-clipping-fix-changed.zip qudurat-mascot-home-dark-fix-changed.zip qudurat-sounds-no-soundtrack-changed.zip; do apply_pkg "$z"; done
base64 --decode -i icon-1024.png.b64 -o QuduratSteps/Assets.xcassets/AppIcon.appiconset/icon-1024.png || true
base64 --decode -i owl.png.b64 -o QuduratSteps/Assets.xcassets/OwlMascot.imageset/OwlMascot.png || true
base64 --decode -i hero.png.b64 -o QuduratSteps/Assets.xcassets/HeroStudents.imageset/HeroStudents.png || true
for z in qudurat-premium-changed.zip qudurat-school-icon-prices-changed.zip qudurat-premium-mascot-all-poses-changed.zip qudurat-milky-warm-icon-changed.zip qudurat-still-music-enar-fix-changed.zip qudurat-home-clipping-fix-changed.zip qudurat-mascot-home-dark-fix-changed.zip qudurat-sounds-no-soundtrack-changed.zip; do apply_pkg "$z" >/dev/null; done
rm -rf qudurat-steps
base64 -i QuduratSteps/Assets.xcassets/AppIcon.appiconset/icon-1024.png -o icon-1024.png.b64 || true
base64 -i QuduratSteps/Assets.xcassets/OwlMascot.imageset/OwlMascot.png -o owl.png.b64 || true
base64 -i QuduratSteps/Assets.xcassets/HeroStudents.imageset/HeroStudents.png -o hero.png.b64 || true
git status --porcelain | head -120 || true
