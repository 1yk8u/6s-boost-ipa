#!/bin/bash
# 一键串联：编译 tweak → 注入 IPA → 签名
# 在 macOS 上运行，需先装好 Theos 与 Xcode 命令行工具。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "========== 6S Boost 全量构建 =========="

echo "==> [1/3] 编译越狱 tweak（Theos）"
cd "$ROOT/Tweaks/6SBoostTweak"
make clean || true
make package

echo "==> [2/3] 定位编译产物"
DYLIB=$(find .theos -name "6SBoostTweak.dylib" | head -1)
[ -n "$DYLIB" ] || { echo "未找到 dylib，编译失败"; exit 1; }
echo "    dylib: $DYLIB"

echo "==> [3/3] 注入 IPA 并签名"
cd "$ROOT"
bash Scripts/inject_and_sign.sh \
  "App/BoostApp.ipa" \
  "Tweaks/6SBoostTweak/$DYLIB" \
  "6SBoost-jailbroken.ipa" \
  "${SIGN_IDENTITY:-}"

echo "========== 构建完成: $ROOT/6SBoost-jailbroken.ipa =========="
echo "同时生成了 deb 包（Tweaks/6SBoostTweak/packages/），可二选一安装："
echo "  · 注入版 IPA：装到设备即可，优化随 App 生效"
echo "  · deb 包：装进 Sileo，开机常驻，效果更彻底"
