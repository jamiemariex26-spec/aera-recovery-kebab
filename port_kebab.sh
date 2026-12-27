#!/usr/bin/env bash
# Ports AERA Recovery's OnePlus 8 Pro (instantnoodlep) tree to the OnePlus 8T (kebab).
# Both phones use the SM8250 platform and A/B recovery partitions.
# Usage: ./port_kebab.sh <android source root>
set -euo pipefail

SRC="${1:?android source root}"
SRC_TREE="$SRC/device/oneplus/instantnoodlep"
DST="$SRC/device/oneplus/kebab"
HERE="$(cd "$(dirname "$0")" && pwd)"

[ -d "$SRC_TREE" ] || git clone --depth=1 -b aera-16.0 \
  https://github.com/AERA-Recovery/android_device_oneplus_instantnoodlep-AERA.git "$SRC_TREE"
rm -rf "$DST"
cp -a "$SRC_TREE" "$DST"
rm -rf "$DST/.git"
cd "$DST"

# Rename the source codename in paths and text.
find . -depth -name '*instantnoodlep*' -print0 | while IFS= read -r -d '' f; do
  mv "$f" "${f//instantnoodlep/kebab}"
done
grep -rlI 'instantnoodlep' . | xargs -r sed -i 's/instantnoodlep/kebab/g'
grep -rlI 'OnePlus 8 Pro' . | xargs -r sed -i 's/OnePlus 8 Pro/OnePlus 8T/g'

# Set the 8T panel and product dimensions.
for f in BoardConfig.mk aera_kebab.mk twrp_kebab.mk vendorsetup.sh device.mk; do
  [ -f "$f" ] || continue
  sed -i \
    -e 's/1440 x 3168/1080 x 2400/g' \
    -e 's/1440/1080/g' \
    -e 's/3168/2400/g' \
    -e 's/AERA_SCREEN_H[[:space:]]*:=[[:space:]]*.*/AERA_SCREEN_H := 2400/' \
    -e 's/AERA_STATUS_INDENT_LEFT[[:space:]]*:=[[:space:]]*.*/AERA_STATUS_INDENT_LEFT := 0/' \
    -e 's/AERA_STATUS_INDENT_RIGHT[[:space:]]*:=[[:space:]]*.*/AERA_STATUS_INDENT_RIGHT := 0/' \
    -e 's/AERA_DEVICE_VERSION[[:space:]]*:=[[:space:]]*.*/AERA_DEVICE_VERSION := OnePlus_8T/' \
    -e 's/TARGET_SCREEN_DENSITY[[:space:]]*:=[[:space:]]*[0-9]*:/TARGET_SCREEN_DENSITY := 450:/g' \
    -e 's/TARGET_SCREEN_DENSITY[[:space:]]*:=[[:space:]]*[0-9]*$/TARGET_SCREEN_DENSITY := 450/' "$f"
done

cat >> BoardConfig.mk <<'MK'

# OnePlus 8T display
TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 2400
TARGET_SCREEN_DENSITY := 450
MK

# Set 8T OTA/device assertions. lemonkebab (OnePlus 9R) is intentionally excluded.
grep -q 'TARGET_OTA_ASSERT_DEVICE' BoardConfig.mk && \
  sed -i -E 's/^(TARGET_OTA_ASSERT_DEVICE[[:space:]:]*=).*/\1 kebab,OnePlus8T,KB2001,KB2002,KB2003,KB2005,KB2007/' BoardConfig.mk || \
  echo 'TARGET_OTA_ASSERT_DEVICE := kebab,OnePlus8T,KB2001,KB2002,KB2003,KB2005,KB2007' >> BoardConfig.mk

if [ -f vendorsetup.sh ]; then
  sed -i \
    -e 's/FDEVICE="instantnoodlep"/FDEVICE="kebab"/' \
    -e 's/TARGET_DEVICE_ALT="[^"]*"/TARGET_DEVICE_ALT="kebab,OnePlus8T,KB2001,KB2002,KB2003,KB2005,KB2007"/' \
    vendorsetup.sh
fi

# Set the Android product identity for the generated Kebab target.
sed -i \
  -e 's/PRODUCT_DEVICE[[:space:]]*:=[[:space:]]*.*/PRODUCT_DEVICE := kebab/' \
  -e 's/PRODUCT_NAME[[:space:]]*:=[[:space:]]*.*/PRODUCT_NAME := twrp_kebab/' \
  -e 's/PRODUCT_RELEASE_NAME[[:space:]]*:=[[:space:]]*.*/PRODUCT_RELEASE_NAME := kebab/' \
  -e 's/PRODUCT_MODEL[[:space:]]*:=[[:space:]]*.*/PRODUCT_MODEL := OnePlus 8T/' \
  twrp_kebab.mk

sed -i \
  -e 's/twrp_instantnoodlep/twrp_kebab/g' \
  -e 's/instantnoodlep/kebab/g' \
  AndroidProducts.mk

# Require the A/B boot-slot support that powers the recovery slot switcher.
grep -q '^AB_OTA_UPDATER := true$' BoardConfig.mk || {
  echo "ERROR: A/B OTA support is not enabled for kebab" >&2
  exit 1
}
grep -q '^AERA_AB_DEVICE_WITH_RECOVERY_PARTITION := 1$' aera_kebab.mk || {
  echo "ERROR: AERA A/B recovery support is not enabled for kebab" >&2
  exit 1
}
grep -q '^    export AERA_AB_DEVICE=1$' vendorsetup.sh || {
  echo "ERROR: AERA A/B device identity is not enabled for kebab" >&2
  exit 1
}

# Optional 8T DTB/DTBO override files placed in the repository's overlay directory.
mkdir -p prebuilt
for f in dtb.img dtbo.img; do
  if [ -f "$HERE/overlay/$f" ]; then
    cp "$HERE/overlay/$f" "prebuilt/$f"
    echo "Using 8T $f override"
  fi
done

# Copy additional 8T tree overrides over the ported tree.
if [ -d "$HERE/overlay/tree" ]; then
  cp -a "$HERE/overlay/tree/." .
fi

# Hard fail when 8 Pro-only build identities remain in key build files.
if grep -RIlE 'instantnoodlep|OnePlus 8 Pro|IN2020|IN2021|IN2023|IN2025' \
  --include='*.mk' --include='*.sh' --include='*.prop' . | grep -q .; then
  echo "ERROR: 8 Pro build identity remains in the generated kebab tree" >&2
  exit 1
fi

echo "kebab tree ready at $DST"
grep -nE 'TARGET_SCREEN_(WIDTH|HEIGHT|DENSITY)|TARGET_OTA_ASSERT_DEVICE' BoardConfig.mk
