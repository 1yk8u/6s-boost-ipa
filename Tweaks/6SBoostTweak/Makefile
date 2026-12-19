# 6S Boost Tweak — Theos Makefile
# 针对 palera1n rootless (iOS 15.x / iPhone 6S A9)

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = 6SBoostTweak

6SBoostTweak_FILES = Tweak.xm
6SBoostTweak_CFLAGS = -fobjc-arc -Wno-unused-parameter
6SBoostTweak_FRAMEWORKS = UIKit CoreLocation

# iPhone 6S 是 arm64；iOS 15 SDK 已不支持 armv7，只编译 arm64 避免链接失败
ARCHS = arm64
# 部署目标设为 15.0，消除 arm64e 工具链警告
6SBoostTweak_COFLAGS = -miphoneos-version-min=15.0

# rootless 设备：安装前缀为 /var/jb
# 若用 rootful 越狱，把下行改为 THEOS_PACKAGE_SCHEME = rootful
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS_MAKE_PATH)/tweak.mk

# 安装后重启 SpringBoard 让 hook 生效
after-install::
	install.exec "killall -9 SpringBoard" || true
