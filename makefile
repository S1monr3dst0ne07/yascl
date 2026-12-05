.PHONY: bindings verify

all: bindings yascl verify
	
yascl: src/** lib/**
	./boot/yascl src/main.yap yascl.out
	./yascl.out  src/main.yap yascl
	-rm yascl.out

verify: yascl
	@# stage 0 exists already.
	@# a.out is stage 1 and b.out is stage 2.

	./yascl src/main.yap a.out > /dev/null
	./a.out src/main.yap b.out > /dev/null

	@diff a.out b.out \
		|| (echo "\n  invalid! (BAD BAD BAD)\n"; false) \
		&& (echo "\n  valid!\n"; true)

	-rm a.out
	-rm b.out

time:
	bash -c 'time ./yascl src/main.yap /tmp/a.out'

bindings:
	./tools/binding/gen.py

expand:
	@# tabs have recently made their way
	@# into the yascl codebase. the vis editor
	@# being the culprit.
	for f in $$(find -name "*.yap"); do \
		expand "$$f" -i -t 4 > "$$f.tmp"; \
		mv "$$f.tmp" "$$f"; \
	done


