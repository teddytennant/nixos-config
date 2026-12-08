# make switch      rebuild this machine
# make test        build + activate, don't add a boot entry (linux)
# make up          bump flake inputs
#
# HOST defaults to the hostname on linux and to mbp on the mac.

ifeq ($(shell uname),Darwin)
HOST    ?= mbp

switch:
	sudo darwin-rebuild switch --flake .#$(HOST)

test:
	sudo darwin-rebuild check --flake .#$(HOST)
else
HOST    ?= $(shell hostname)

switch:
	nh os switch . -H $(HOST)

test:
	nh os test . -H $(HOST)
endif

up:
	nix flake update

check:
	nix flake check --all-systems --no-build

.PHONY: switch test up check
