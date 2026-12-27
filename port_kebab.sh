#!/usr/bin/env bash
# Ports AERA Recovery's OnePlus 8 Pro (instantnoodlep) tree to the OnePlus 8T (kebab).
# Both phones use the same SM8250 platform, SDX55 modem, OxygenOS 13 kernel source and A/B recovery partition.
# Usage: ./port_kebab.sh <android source root>
set -euo pipefail
SRC="${1:?android source root}"
SRC_TREE="$SRC/device/oneplus/instantnoodlep"
DST="$SRC/device/oneplus/kebab"
HERE="$(cd "$(dirname "$0")" && pwd)"

[ -d "$SRC_TREE" ] || git clone --depth=1 -b aera-16.0 \
  https://github.com/AERA-Recovery/android_device_oneplus_instantnoodlep-AERA.git "$SRC_TREE"
rm -rf "$DST"; cp -a "$SRC_TREE" "$DST"; rm -rf "$DST/.git"
cd "$DST"

# 1) Rename codename in file names and contents
for f in $(find . -depth -name '*instantnoodlep*'); do mv "$f" "${f//instantnoodlep/kebab}"; done
grep -rlI 'instantnoodlep' . | xargs -r sed -i 's/instantnoodlep/kebab/g'
grep -rlI 'OnePlus 8 Pro' . | xargs -r sed -i 's/OnePlus 8 Pro/OnePlus 8T/g'
grep -rlI 'IN2020\|IN2021\|IN2023\|IN2025' . | xargs -r sed -i \
  -e 's/IN2020/KB2000/g' -e 's/IN2021/KB2001/g' -e 's/IN2023/KB2003/g' -e 's/IN2025/KB2005/g'

# 2) Screen: 8 Pro is 1440x3168 (QHD+), 8T is 1080x2400 (FHD+)
for f in BoardConfig.mk aera_kebab.mk twrp_kebab.mk vendorsetup.sh device.mk; do
  [ -f "$f" ] || continue
  sed -i -E \
    -e 's/(SCREEN_WIDTH[[:space:]:]*=[[:space:]]*)1440/\11080/' \
    -e 's/(SCREEN_HEIGHT[[:space:]:]*=[[:space:]]*)3168/\12400/' \
    -e 's/(SCREEN_DENSITY[[:space:]:]*=[[:space:]]*)[0-9]+/\1420/' \
    -e 's/(TW_THEME[[:space:]:]*=[[:space:]]*)portrait_hdpi/\1portrait_hdpi/' "$f"
done
grep -q 'TARGET_SCREEN_WIDTH' BoardConfig.mk || cat >> BoardConfig.mk <<'MK'

# OnePlus 8T display (added by kebab port)
TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 2400
TARGET_SCREEN_DENSITY := 420
MK

# 3) Device-check / OTA asserts accept 8T names (kebab, lemonkebab = 9R shares kernel but NOT supported here)
grep -q 'TARGET_OTA_ASSERT_DEVICE' BoardConfig.mk && \
  sed -i -E 's/^(TARGET_OTA_ASSERT_DEVICE[[:space:]:]*=).*/\1 kebab,OnePlus8T/' BoardConfig.mk || \
  echo 'TARGET_OTA_ASSERT_DEVICE := kebab,OnePlus8T' >> BoardConfig.mk

# 4) Optional 8T-specific DTB/DTBO overrides (dump from your phone if display/touch fail with the shared ones)
for f in dtb.img dtbo.img; do
  if [ -f "$HERE/overlay/$f" ]; then
    tgt=$(find prebuilt -iname "$f" -o -iname "${f%.img}" | head -1)
    cp "$HERE/overlay/$f" "${tgt:-prebuilt/$f}"; echo "Using 8T $f override"
  fi
done
# 5) Anything else placed in overlay/tree/ is copied over the tree as-is
[ -d "$HERE/overlay/tree" ] && cp -a "$HERE/overlay/tree/." .

echo "kebab tree ready at $DST"
grep -rn 'SCREEN_\(WIDTH\|HEIGHT\|DENSITY\)' BoardConfig.mk || true
