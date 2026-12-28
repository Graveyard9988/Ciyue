#!/bin/bash
set -euo pipefail
tools=$(ls -d "$ANDROID_HOME"/build-tools/*|sort -V|tail -1)
"$tools/apksigner" sign --ks "${VOICE_KEYSTORE:?}" --ks-key-alias voice --ks-pass env:VOICE_STORE_PASSWORD --out stable.apk voice-source/app/build/outputs/apk/release/app-release-unsigned.apk
"$tools/apksigner" verify --print-certs stable.apk
