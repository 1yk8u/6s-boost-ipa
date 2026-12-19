#!/bin/bash
# ============================================================
# ci_build.sh — 在 macOS（本地或 GitHub Actions）上一键构建：
#   1. xcodegen 生成工程 → xcodebuild 编译 SwiftUI App
#   2. Theos 编译越狱 tweak 为 dylib
#   3. 注入 dylib 到 App + ldid 假签名 → 可安装的 IPA
#   4. 同时产出 deb 包（SpringBoard 常驻增强）
# 用法：bash Scripts/ci_build.sh
# ============================================================
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$ROOT/output"
mkdir -p "$OUT"

echo "========== [1/5] 生成 Xcode 工程 =========="
xcodegen generate --spec project.yml

echo "========== [2/5] 编译 SwiftUI App（未签名） =========="
xcodebuild clean build \
  -project BoostApp.xcodeproj \
  -scheme BoostApp \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUT/derivedData" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  >/dev/null

APP="$OUT/derivedData/Build/Products/Release-iphoneos/BoostApp.app"
[ -d "$APP" ] || { echo "编译失败：找不到 $APP"; exit 1; }
echo "App 产物: $APP"

echo "========== [3/5] 编译越狱 tweak（Theos） =========="
DYLIB=""
if command -v make >/dev/null && [ -n "${THEOS:-}" ]; then
  # tweak 编译失败不阻断整体：降级为纯 App IPA
  if (cd "$ROOT/Tweaks/6SBoostTweak" && make clean >/dev/null 2>&1 || true && make); then
    DYLIB=$(find "$ROOT/Tweaks/6SBoostTweak/.theos" -name "6SBoostTweak.dylib" 2>/dev/null | head -1)
    # 额外打包 deb：安装到 Sileo 后 tweak 常驻 SpringBoard，系统级优化才真正生效
    echo "---- 打包 deb（rootless）----"
    if (cd "$ROOT/Tweaks/6SBoostTweak" && make package); then
      DEB=$(find "$ROOT/Tweaks/6SBoostTweak/packages" -name "*.deb" 2>/dev/null | head -1 || true)
      if [ -n "$DEB" ]; then
        cp "$DEB" "$OUT/"
        echo "deb 产物: $OUT/$(basename "$DEB")"
      else
        echo "⚠️ make package 成功但未找到 deb，检查 packages/ 目录"
      fi
    else
      echo "⚠️ deb 打包失败（IPA 不受影响）"
    fi
  else
    echo "⚠️ tweak 编译失败，降级为纯 App IPA（系统级优化需单独装 deb）"
  fi
else
  echo "未检测到 Theos，跳过 tweak 编译（将产出纯 App IPA）"
fi

echo "========== [4/5] 组装 IPA =========="
PAYLOAD="$OUT/ipa_root/Payload"
rm -rf "$OUT/ipa_root"
mkdir -p "$PAYLOAD"
cp -R "$APP" "$PAYLOAD/"

if [ -n "$DYLIB" ] && [ -f "$DYLIB" ]; then
  cp "$DYLIB" "$PAYLOAD/BoostApp.app/6SBoostTweak.dylib"
  BIN="$PAYLOAD/BoostApp.app/BoostApp"
  if command -v insert_dylib >/dev/null; then
    insert_dylib --strip-codesig --inplace --all-yes \
      "@executable_path/6SBoostTweak.dylib" "$BIN"
    echo "dylib 已注入"
  else
    echo "警告：未安装 insert_dylib，dylib 未注入（App 仍可用）"
  fi
  # ldid 假签名：让未签名二进制能在越狱设备运行
  if command -v ldid >/dev/null; then
    ldid -S "$BIN"
    ldid -S "$PAYLOAD/BoostApp.app/6SBoostTweak.dylib"
    echo "ldid 假签名完成"
  fi
fi

(cd "$OUT/ipa_root" && zip -qry "$OUT/6SBoost-jailbroken.ipa" Payload)
echo "IPA 产物: $OUT/6SBoost-jailbroken.ipa"

echo "========== [5/5] 完成 =========="
ls -lh "$OUT"/*.ipa "$OUT"/*.deb 2>/dev/null || true
