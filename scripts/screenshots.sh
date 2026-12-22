#!/bin/bash
# لقطات للواجهات في الوضعين على محاكي iPhone 17 Pro Max.
set -euo pipefail
app=$1
output=$2
device="iPhone 17 Pro Max"
mkdir -p "$output"
xcrun simctl bootstatus "$device" -b >/dev/null
xcrun simctl install "$device" "$app"
xcrun simctl status_bar "$device" override --time 9:41 --batteryState charged --batteryLevel 100
# التشغيل الأول أبطأ، فلا نلتقط منه.
xcrun simctl launch "$device" com.iicyber.qirat -skipSplash YES >/dev/null
sleep 8

capture() {
  local name=$1 wait=$2
  shift 2
  xcrun simctl launch --terminate-running-process "$device" com.iicyber.qirat "$@" >/dev/null
  sleep "$wait"
  xcrun simctl io "$device" screenshot --type=png "$output/$name.png" >/dev/null 2>&1
}

# الرسم ثلاثي الأبعاد بطيء في محاكي الخادم، فنلتقط مرتين.
capture splash 8 -demo splash
sleep 12
xcrun simctl io "$device" screenshot --type=png "$output/splash-late.png" >/dev/null 2>&1

for theme in light dark; do
  for demo in vat percent discount fx picker; do
    capture "$demo-$theme" 3 -skipSplash YES -theme "$theme" -demo "$demo"
  done
done

xcrun simctl terminate "$device" com.iicyber.qirat
sleep 4
xcrun simctl io "$device" screenshot --type=png "$output/home.png" >/dev/null 2>&1

# معاينة الأيقونة بتأثير Liquid Glass كما يرسمها النظام.
ictool=$(find "$(xcode-select -p)/.." -path '*Icon Composer.app*' -name ictool 2>/dev/null | head -1)
if [ -n "$ictool" ]; then
  for rendition in Default Dark TintedDark ClearLight; do
    "$ictool" Qirat/Resources/AppIcon.icon --export-image --output-file "$output/icon-$rendition.png" \
      --platform iOS --rendition "$rendition" --width 1024 --height 1024 --scale 1 || echo "::warning::تعذّرت معاينة الأيقونة: $rendition"
  done
fi
