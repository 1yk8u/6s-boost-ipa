#!/bin/bash
# ============================================================
# inject_and_sign.sh
# 把越狱 tweak 编译出的 dylib 注入 IPA，并重签名。
# 运行前先确认：
#   1. 已用 Theos 编译 tweak，得到 .theos/obj/6SBoostTweak.dylib
#   2. 已用 Xcode Archive 导出未签名/已签名的 IPA
#   3. 本机装了 insert_dylib 与 ldid / codesign
# ============================================================
set -euo pipefail

IPA_IN="${1:-App/BoostApp.ipa}"
TWEAK_DYLIB="${2:-Tweaks/6SBoostTweak/.theos/obj/6SBoostTweak.dylib}"
IPA_OUT="${3:-6SBoost-jailbroken.ipa}"
SIGN_IDENTITY="${4:-}"   # 例：Apple Development: Your Name (TEAMID)
BUNDLE_ID="com.6sboost.app"

echo "==> [1/5] 检查输入文件"
[ -f "$IPA_IN" ]       || { echo "找不到 IPA: $IPA_IN"; exit 1; }
[ -f "$TWEAK_DYLIB" ]  || { echo "找不到 dylib: $TWEAK_DYLIB（先跑 make）"; exit 1; }

WORKDIR=$(mktemp -d)
echo "==> 工作目录: $WORKDIR"

echo "==> [2/5] 解包 IPA"
unzip -q "$IPA_IN" -d "$WORKDIR/Payload"
APPDIR=$(find "$WORKDIR/Payload" -maxdepth 1 -name "*.app" | head -1)
[ -n "$APPDIR" ] || { echo "IPA 内找不到 .app"; exit 1; }
APPNAME=$(basename "$APPDIR")
BINARY="$APPDIR/${APPNAME%.app}"

echo "==> [3/5] 复制 dylib 到 App 并注入 LC_LOAD_DYLIB"
cp "$TWEAK_DYLIB" "$APPDIR/6SBoostTweak.dylib"
insert_dylib --strip-codesig --inplace --all-yes \
  "@executable_path/6SBoostTweak.dylib" "$BINARY"

echo "==> [4/5] 修复权限与依赖"
chmod 755 "$APPDIR/6SBoostTweak.dylib"
# 让 dylib 依赖 CydiaSubstrate（rootless 路径）
install_name_tool -change \
  "/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate" \
  "/var/jb/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate" \
  "$APPDIR/6SBoostTweak.dylib" 2>/dev/null || true

echo "==> [5/5] 重签名并打包"
if [ -n "$SIGN_IDENTITY" ]; then
  # 正式签名（需要开发者证书 + 描述文件）
  codesign -f -s "$SIGN_IDENTITY" --entitlements entitlements.plist \
    "$APPDIR/6SBoostTweak.dylib"
  codesign -f -s "$SIGN_IDENTITY" --deep "$APPDIR"
else
  # 越狱设备常用：ad-hoc 假签名（ldid），设备需越狱
  ldid -S "$APPDIR/6SBoostTweak.dylib"
  ldid -S "$BINARY"
fi

(cd "$WORKDIR" && zip -qry "$OLDPWD/$IPA_OUT" Payload)
rm -rf "$WORKDIR"

echo "==> 完成: $IPA_OUT"
echo "==> 用 Sileo / TrollStore / AltStore 安装到越狱设备。"
