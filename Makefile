.PHONY: neo test-neo check
neo:
	bash scripts/native.sh

test-neo:
	bash scripts/native.sh test-neo

check:
	swift test
	swift build -c release
	sh scripts/smoke.sh .build/release/macscore
