TARGET := iphone:clang:latest:15.0
ARCHS := arm64
DEBUG = 1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = HamidBacA4
HamidBacA4_FILES = main.m AppDelegate.m MainViewController.m
HamidBacA4_FRAMEWORKS = UIKit Foundation CoreGraphics WebKit
HamidBacA4_CODESIGN_FLAGS = -Sentitlements.plist
HamidBacA4_INFO_PLIST = Info.plist
HamidBacA4_LDFLAGS = -fuse-ld=lld

include $(THEOS_MAKE_PATH)/application.mk

after-stage::
	cp -f Info.plist $(THEOS_STAGING_DIR)/Applications/HamidBacA4.app/Info.plist
	cp -f index.html $(THEOS_STAGING_DIR)/Applications/HamidBacA4.app/index.html
	mkdir -p $(THEOS_STAGING_DIR)/Payload
	cp -r $(THEOS_STAGING_DIR)/Applications/HamidBacA4.app $(THEOS_STAGING_DIR)/Payload/
	cd $(THEOS_STAGING_DIR) && rm -f HamidBacA4.ipa && zip -r9 HamidBacA4.ipa Payload
