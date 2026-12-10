#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Local Android build using the unchanged iOS components and Vulkan library from
# the pinned upstream CI APK. See BUILD.md for provenance and the full-source build.
set -euo pipefail
apk=$(realpath "${1:?path to iDroid-79278cf.apk}")
cd "$(dirname "$0")/.."
base=79278cf727e75bc5b0904362b983cee4d5767127
expected=e7871b00888195f6aeb31793444731e014ce6a13b01a5972db6e7be9e5ad73c8
printf '%s  %s\n' "$expected" "$apk" | sha256sum -c -
git diff --exit-code "$base" -- guest gpu/patches gpu/bundle scripts/build-audio.sh scripts/build-dns.sh scripts/build-installer.sh scripts/build-gpu.sh
pins() { sed -n '/^SOURCES=/,/metal2vulkan https:/p'; }
diff -u <(git show "$base:scripts/gpu-sources.sh" | pins) <(pins <scripts/gpu-sources.sh)
scripts/gpu-sources.sh
mkdir -p build/{baseline,guest-audio,guest-installer,guest-dns,gpu/{bundle,dist/{lib,bin,include}}}
unzip -qo "$apk" 'assets/audio/*' 'assets/gpu/*' 'assets/daemons/*' -d build/baseline
assets=build/baseline/assets
cp -R "$assets/audio/iDroidAudio.driver" build/guest-audio/
cp -R "$assets/gpu/reims-graphics.bundle" build/gpu/bundle/
cp "$assets/daemons/idroid-installd" build/guest-installer/
cp "$assets/daemons/idroid-dns" build/guest-dns/
unzip -p "$apk" lib/arm64-v8a/libreims_vgpu.so > build/gpu/dist/lib/libreims_vgpu.so
unzip -p "$apk" lib/arm64-v8a/libreims_vgpu_compile.so > build/gpu/dist/bin/reims-vgpu-compile
cp work/src/reims-vgpu/crates/reims-vgpu-c/include/reims_vgpu.h build/gpu/dist/include/
scripts/build.sh
scripts/build-gpu.sh host
scripts/build-apk.sh 2>&1 | tee build/apk.log
if grep -q '^build-apk.sh: no' build/apk.log; then exit 1; fi
tests/android/run.sh
