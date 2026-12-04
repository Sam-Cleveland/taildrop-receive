PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

install:
	install -Dm755 taildrop-receive $(DESTDIR)$(BINDIR)/taildrop-receive
	sed 's|@BINDIR@|$(BINDIR)|' taildrop-receive.service | install -Dm644 /dev/stdin $(DESTDIR)$(PREFIX)/share/systemd/user/taildrop-receive.service

test:
	./test.sh

.PHONY: install test
