FILTER  = frontmatter.lua
INPUTS  = $(wildcard test/input/*.md)

.PHONY: test generate-tests clean

test:
	@failed=0; \
	for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		fmt=latex; \
		[ "$$name" = "html" ] && fmt=html; \
		pandoc --lua-filter=$(FILTER) $$f -t $$fmt > /tmp/fm_$$name.out 2>/tmp/fm_$$name.err; \
		if diff -q /tmp/fm_$$name.out test/expected/$$name.out > /dev/null 2>&1; then \
			echo "PASS: $$name"; \
		else \
			echo "FAIL: $$name"; \
			diff /tmp/fm_$$name.out test/expected/$$name.out; \
			failed=1; \
		fi; \
	done; \
	exit $$failed

generate-tests:
	@mkdir -p test/expected
	@for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		fmt=latex; \
		[ "$$name" = "html" ] && fmt=html; \
		pandoc --lua-filter=$(FILTER) $$f -t $$fmt > test/expected/$$name.out 2>/dev/null; \
		echo "Generated: $$name"; \
	done

clean:
	rm -f /tmp/fm_*.out /tmp/fm_*.err
