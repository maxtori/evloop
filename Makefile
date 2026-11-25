.PHONY: all build test promote clean

all: build

build:
	@dune build

test:
	@dune test

promote:
	@dune promote

clean:
	@dune clean
