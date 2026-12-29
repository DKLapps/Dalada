#!/usr/bin/env bash
# Кладёт карту (MBTiles) в archive/ бакета и сверяет копию: bash map/archive.sh FILE
set -euo pipefail

name="tiles-$(date -u +%Y%m%d-%H%M).mbtiles"
rclone copyto --s3-no-head "$1" "r2:$R2_BUCKET/archive/$name"
rclone cat "r2:$R2_BUCKET/archive/$name" | cmp - "$1" \
  || { echo "::error::Копия карты в архиве не совпадает с отправленной"; exit 1; }
echo "Карта в архиве: \`archive/$name\` (вернуть — поле «restore»)" | tee -a "$GITHUB_STEP_SUMMARY"
