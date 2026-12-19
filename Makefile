OBNC ?= obnc

.PHONY: test clean

test:
	$(OBNC) JsonTests.obn -o /tmp/json-tests-$$$$ && /tmp/json-tests-$$$$

clean:
	rm -rf .obnc
