APP = ClaudeBar
DIST = dist/$(APP).app

.PHONY: build app run install clean

build:
	swift build -c release

app: build
	rm -rf $(DIST)
	mkdir -p $(DIST)/Contents/MacOS
	cp Resources/Info.plist $(DIST)/Contents/Info.plist
	cp .build/release/$(APP) $(DIST)/Contents/MacOS/$(APP)
	codesign --force --sign - $(DIST)

run: app
	open $(DIST)

install: app
	rm -rf /Applications/$(APP).app
	cp -R $(DIST) /Applications/
	open /Applications/$(APP).app

clean:
	swift package clean
	rm -rf dist
