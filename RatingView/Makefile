XCODE=$$(xcode-select -p | sed 's@/Contents/Developer@@')

open:
	@echo "Opening with ${XCODE}"
	@open -a ${XCODE} .

build:
	swift build

test:
	swift test
