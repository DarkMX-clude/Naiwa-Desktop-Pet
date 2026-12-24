SHELL := /bin/bash
APP := build/奶蛙/奶蛙.app
CONTENTS := $(APP)/Contents
PROGRAM := $(CONTENTS)/MacOS/奶蛙
ARCHIVE := build/Naiwa-Desktop-Pet-macOS.zip
ARCHS := -arch arm64 -arch x86_64
FLAGS := -mmacosx-version-min=13.0 -fobjc-arc -fblocks -O2 -Wall -Wextra -Wno-unused-parameter
FRAMEWORKS := -framework Cocoa -framework CoreGraphics -framework ImageIO

.PHONY: all test package
all:
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	plutil -lint Resources/Info.plist
	cp Resources/Info.plist "$(CONTENTS)/"
	cp Resources/Naiwa.png Resources/Naiwa.icns "$(CONTENTS)/Resources/"
	cp "docs/使用说明.txt" "build/奶蛙/"
	xcrun clang $(ARCHS) $(FLAGS) $(FRAMEWORKS) Sources/Naiwa.m -o "$(PROGRAM)"
	strip -x "$(PROGRAM)"
	codesign --force --sign - --options runtime --timestamp=none "$(APP)"
	codesign --verify --all-architectures --deep --strict "$(APP)"
	lipo "$(PROGRAM)" -verify_arch arm64 x86_64

test: all
	xcrun clang $(FLAGS) $(FRAMEWORKS) -ISources Tests/NaiwaTests.m -o build/NaiwaTests
	cd "build/奶蛙" && ../NaiwaTests

package: test
	python3 Scripts/package.py
	@shasum -a 256 "$(ARCHIVE)"
