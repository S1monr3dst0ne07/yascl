.PHONY: bindings verify

all: bindings yascl verify
	
yascl: src/** lib/**
	./boot/yascl src/main.yap yascl.out
	./yascl.out  src/main.yap yascl
	-rm yascl.out

verify: yascl
	./yascl src/main.yap self.out > /dev/null
	@diff self.out yascl \
		|| (echo "\n  invalid! (BAD BAD BAD)\n"; false) \
		&& (echo "\n  valid!\n"; true)
	-rm self.out

bindings:
	./tools/binding/gen.py
