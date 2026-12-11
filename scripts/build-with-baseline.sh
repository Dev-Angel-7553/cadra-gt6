#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build the Cadra Android app, kernel, firmware tool and GPU host locally.
# Extract the unchanged guest bundles and graphics libraries from the pinned release.
set -euo pipefail
apk=$(realpath "${1:?path to iDroid-v0.5.apk}")
cd "$(dirname "$0")/.."
base=45d4d3555579f8559c50af30fed0b27c101c5cef
expected=6e5079828526072a94c3fdef3dc7671f366d9bcd2f9b557ef8b2d9fefd0860c8
printf '%s  %s\n' "$expected" "$apk" | sha256sum -c -
git diff --exit-code "$base" -- guest gpu/{patches,bundle,sources.lock,env.sh,host/vulkan_shim.c} scripts/{build-audio,build-camera,build-dns,build-installer,build-gpu,gpu-sources}.sh
export IDROID_GPU_SRC=${IDROID_GPU_SRC:-$PWD/work/baseline-gpu-src}
scripts/gpu-sources.sh reims-vgpu
mkdir -p build/{baseline,camera,guest-audio,guest-installer,guest-dns,gpu/{bundle,bundle-watch,driver,dist/{lib,bin,include}}}
unzip -qo "$apk" 'assets/*' -d build/baseline
assets=build/baseline/assets
cp -R "$assets/audio/iDroidAudio.driver" build/guest-audio/
cp -R "$assets/gpu/reims-graphics.bundle" build/gpu/bundle/
cp -R "$assets/gpu-watch/reims-graphics.bundle" build/gpu/bundle-watch/
cp "$assets/camera/ISP.mediacapture" build/camera/
cp "$assets/daemons/idroid-installd" build/guest-installer/
cp "$assets/daemons/idroid-dns" build/guest-dns/
for name in vulkan_freedreno idroid_vulkan file_redirect_hook gsl_alloc_hook hook_impl main_hook; do
    unzip -p "$apk" "lib/arm64-v8a/lib$name.so" > "build/gpu/driver/lib$name.so"
done
sed -n '/^== Mesa /,$p' "$assets/NOTICES.txt" > build/gpu/driver/LICENSES.txt
test -s build/gpu/driver/LICENSES.txt
unzip -p "$apk" lib/arm64-v8a/libreims_vgpu.so > build/gpu/dist/lib/libreims_vgpu.so
unzip -p "$apk" lib/arm64-v8a/libreims_vgpu_compile.so > build/gpu/dist/bin/reims-vgpu-compile
cp "$IDROID_GPU_SRC"/reims-vgpu/crates/reims-vgpu-c/include/reims_vgpu.h build/gpu/dist/include/
scripts/build.sh
scripts/build-gpu.sh host
scripts/build-apk.sh 2>&1 | tee build/apk.log
if grep -q '^build-apk.sh: no' build/apk.log; then exit 1; fi
tests/android/run.sh
