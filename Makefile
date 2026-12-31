APP = Menu Bar Weather.app
APPDIR ?= $(HOME)/Applications
BIN = menubar-weather

.PHONY: build icon test install uninstall clean

build:
	swift build -c release
	rm -rf ".build/$(APP)"
	mkdir -p ".build/$(APP)/Contents/MacOS" ".build/$(APP)/Contents/Resources"
	cp Info.plist ".build/$(APP)/Contents/"
	cp Icon/AppIcon.icns ".build/$(APP)/Contents/Resources/"
	cp "$$(swift build -c release --show-bin-path)/$(BIN)" ".build/$(APP)/Contents/MacOS/"
	codesign --force --sign - ".build/$(APP)"

# Remakes the icon file after a change to its drawing.
icon:
	rm -rf .build/AppIcon.iconset
	swift Icon/make-icon.swift Icon/AppIcon.svg .build/AppIcon.iconset
	iconutil --convert icns --output Icon/AppIcon.icns .build/AppIcon.iconset

test:
	swift test

install: build
	mkdir -p "$(APPDIR)"
	-pkill -x $(BIN)
	rm -rf "$(APPDIR)/$(APP)"
	cp -R ".build/$(APP)" "$(APPDIR)/"
	open "$(APPDIR)/$(APP)"

uninstall:
	-pkill -x $(BIN)
	rm -rf "$(APPDIR)/$(APP)"

clean:
	rm -rf .build
