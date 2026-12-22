#!/bin/bash
# يعيد تجميع حزمة الخطوط من أسرار المستودع. بدونها يُبنى التطبيق بخط النظام.
set -euo pipefail
output=Qirat/Resources/Fonts.qfont
encoded="${FONTS_1:-}${FONTS_2:-}${FONTS_3:-}${FONTS_4:-}${FONTS_5:-}${FONTS_6:-}${FONTS_7:-}${FONTS_8:-}${FONTS_9:-}"
if [ -z "$encoded" ]; then
  echo "::warning::أسرار الخط FONTS_1.. غير موجودة، لذلك سيُستخدم خط النظام."
  exit 0
fi
printf %s "$encoded" | tr -d '[:space:]' | base64 -D > "$output"
if [ "$(head -c 4 "$output")" != "QFN1" ]; then
  echo "::error::حزمة الخط غير صالحة. تأكد من ترتيب الأسرار FONTS_1.. واكتمالها."
  exit 1
fi
