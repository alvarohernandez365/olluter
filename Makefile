# olluter - development checks

.PHONY: check

check:
	bash -n olluter && bash -n install.sh
	for f in tests/*.sh; do bash -n "$$f" || exit 1; done
	bash tests/run.sh
