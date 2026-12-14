#!/usr/bin/env bash
# 在 Linux 上交叉编译 Xing AI，产出未签名 IPA
set -euo pipefail

SDK_PATH="${SDK_PATH:?需要设置 SDK_PATH 指向 iPhoneOS*.sdk}"
CC="${CC:-clang}"
MIN_IOS="${MIN_IOS:-15.0}"
NAME="XingChat"
TARGET="arm64-apple-ios${MIN_IOS}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

echo "== 环境 =="
"$CC" --version | head -2
echo "SDK: $SDK_PATH"
ls "$SDK_PATH/System/Library/Frameworks/UIKit.framework/UIKit.tbd" >/dev/null && echo "UIKit.tbd OK"

FLAGS=(-target "$TARGET" -isysroot "$SDK_PATH" -fobjc-arc -O2
       -Wno-deprecated-declarations -Wno-unused-parameter -Wno-macro-redefined -I Sources
       -DTARGET_OS_IPHONE=1 -DTARGET_OS_IOS=1 -DTARGET_OS_MAC=1 -DTARGET_OS_OSX=0
       -DTARGET_OS_SIMULATOR=0 -DTARGET_OS_EMBEDDED=1 -DTARGET_OS_WATCH=0 -DTARGET_OS_TV=0
       -DTARGET_OS_VISION=0 -DTARGET_OS_MACCATALYST=0 -DTARGET_CPU_ARM64=1 -DTARGET_CPU_X86_64=0
       -F"$SDK_PATH/System/Library/SubFrameworks"
       -F"$SDK_PATH/System/Library/PrivateFrameworks"
       -F"$SDK_PATH/System/Library/Frameworks")

echo "== 图标 =="
mkdir -p build/icons
NEED_ICONS=0
if [ ! -f build/icons/AppIcon1024.png ] || [ ! -f build/icons/AppIcon120.png ] || [ ! -f build/icons/AppIcon180.png ]; then
  NEED_ICONS=1
fi
if [ "$NEED_ICONS" = "1" ]; then
  if command -v node >/dev/null 2>&1; then
    echo "  用 node 生成"
    for sz in 120 180 1024; do
      ICON_SIZE=$sz node tools/mkicons.mjs "build/icons/AppIcon${sz}.png" >/dev/null
    done
  elif command -v python3 >/dev/null 2>&1; then
    echo "  用 python3 生成"
    for sz in 120 180 1024; do
      python3 tools/mkicons.py $sz "build/icons/AppIcon${sz}.png" >/dev/null
    done
  elif command -v python >/dev/null 2>&1; then
    echo "  用 python 生成"
    for sz in 120 180 1024; do
      python tools/mkicons.py $sz "build/icons/AppIcon${sz}.png" >/dev/null
    done
  else
    echo "  没有 node/python，跳过图标（也能装，只是桌面图标是空白）"
  fi
fi
ls -l build/icons || true

echo "== 编译 =="
rm -rf build/obj
mkdir -p build/obj
OBJS=()
for f in Sources/*.m; do
  base="$(basename "$f" .m)"
  echo "  CC $base"
  "$CC" "${FLAGS[@]}" -c "$f" -o "build/obj/$base.o"
  OBJS+=("build/obj/$base.o")
done

echo "== 链接 =="
"$CC" "${FLAGS[@]}" "${OBJS[@]}" -o "build/$NAME" \
  -fuse-ld=lld -Wl,-fixup_chains \
  -framework UIKit -framework Foundation -framework CoreGraphics \
  -framework QuartzCore -framework Photos -framework PhotosUI
if command -v file >/dev/null 2>&1; then file "build/$NAME"; fi
if command -v llvm-objdump >/dev/null 2>&1; then llvm-objdump --macho --dylibs-used "build/$NAME" || true; fi

echo "== 组装 .app =="
APP="build/Payload/$NAME.app"
rm -rf build/Payload
mkdir -p "$APP"
cp "build/$NAME" "$APP/"
cp Info.plist "$APP/"
printf 'APPL????' > "$APP/PkgInfo"
if [ -f build/icons/AppIcon120.png ]; then
  cp build/icons/AppIcon120.png "$APP/AppIcon60x60@2x.png"
  cp build/icons/AppIcon180.png "$APP/AppIcon60x60@3x.png"
  cp build/icons/AppIcon1024.png "$APP/AppIcon1024.png"
fi
chmod +x "$APP/$NAME"
ls -lh "$APP"

echo "== 打包 IPA =="
rm -f "build/${NAME}-unsigned.ipa"
( cd build && zip -qry "${NAME}-unsigned.ipa" Payload )
ls -lh "build/${NAME}-unsigned.ipa"
echo "DONE"
