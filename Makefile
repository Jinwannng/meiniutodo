.PHONY: build test app

build:
	swift build

test:
	swift test

app:
	./scripts/build-app.sh
