APP = ClaudeBar
DIST = dist/$(APP).app

# Stable code-signing identity. A stable signature keeps the Keychain
# "Always Allow" grant valid across rebuilds — ad-hoc signing re-prompts for
# the password on every build because its designated requirement is pinned to
# the binary hash, which changes each time. Override with `make SIGN_ID=...`.
SIGN_ID ?= Apple Development: gurievinvest@gmail.com (4FTL67CFFZ)

.PHONY: build app run install clean

build:
	swift build -c release

app: build
	rm -rf $(DIST)
	mkdir -p $(DIST)/Contents/MacOS
	cp Resources/Info.plist $(DIST)/Contents/Info.plist
	cp .build/release/$(APP) $(DIST)/Contents/MacOS/$(APP)
	codesign --force --options runtime --sign "$(SIGN_ID)" $(DIST)

run: app
	open $(DIST)

install: app
	rm -rf /Applications/$(APP).app
	cp -R $(DIST) /Applications/
	open /Applications/$(APP).app

clean:
	swift package clean
	rm -rf dist
