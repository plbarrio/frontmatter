FILTER  = frontmatter.lua
INPUTS  = $(wildcard test/input/*.md)

.PHONY: test test-quarto generate-tests clean

test:
	@failed=0; \
	for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		fmt=latex; \
		[ "$$name" = "html" ] && fmt=html; \
		pandoc --lua-filter=$(FILTER) $$f -t $$fmt > /tmp/fm_$$name.out 2>/tmp/fm_$$name.err; \
		stdout_ok=1; stderr_ok=1; \
		if ! diff -q /tmp/fm_$$name.out test/expected/$$name.out > /dev/null 2>&1; then \
			echo "FAIL: $$name (stdout)"; \
			diff /tmp/fm_$$name.out test/expected/$$name.out; \
			stdout_ok=0; failed=1; \
		fi; \
		if [ -f test/expected/$$name.err ]; then \
			if ! diff -q /tmp/fm_$$name.err test/expected/$$name.err > /dev/null 2>&1; then \
				echo "FAIL: $$name (stderr)"; \
				diff /tmp/fm_$$name.err test/expected/$$name.err; \
				stderr_ok=0; failed=1; \
			fi; \
		elif [ -s /tmp/fm_$$name.err ]; then \
			echo "FAIL: $$name (unexpected stderr)"; \
			cat /tmp/fm_$$name.err; \
			stderr_ok=0; failed=1; \
		fi; \
		[ $$stdout_ok -eq 1 ] && [ $$stderr_ok -eq 1 ] && echo "PASS: $$name"; \
	done; \
	exit $$failed
	
test-quarto:
	@failed=0; \
	for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		fmt=latex; \
		[ "$$name" = "html" ] && fmt=html; \
		quarto pandoc --lua-filter=$(FILTER) $$f -t $$fmt > /tmp/fm_q_$$name.out 2>/tmp/fm_q_$$name.err; \
		stdout_ok=1; stderr_ok=1; \
		if ! diff -q /tmp/fm_q_$$name.out test/expected/$$name.out > /dev/null 2>&1; then \
			echo "FAIL [quarto]: $$name (stdout)"; \
			diff /tmp/fm_q_$$name.out test/expected/$$name.out; \
			stdout_ok=0; failed=1; \
		fi; \
		if [ -f test/expected/$$name.err ]; then \
			if ! diff -q /tmp/fm_q_$$name.err test/expected/$$name.err > /dev/null 2>&1; then \
				echo "FAIL [quarto]: $$name (stderr)"; \
				diff /tmp/fm_q_$$name.err test/expected/$$name.err; \
				stderr_ok=0; failed=1; \
			fi; \
		elif [ -s /tmp/fm_q_$$name.err ]; then \
			echo "FAIL [quarto]: $$name (unexpected stderr)"; \
			cat /tmp/fm_q_$$name.err; \
			stderr_ok=0; failed=1; \
		fi; \
		[ $$stdout_ok -eq 1 ] && [ $$stderr_ok -eq 1 ] && echo "PASS [quarto]: $$name"; \
	done; \
	exit $$failed
	
generate-tests:
	@mkdir -p test/expected
	@for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		fmt=latex; \
		[ "$$name" = "html" ] && fmt=html; \
		pandoc --lua-filter=$(FILTER) $$f -t $$fmt > test/expected/$$name.out 2>test/expected/$$name.err.tmp; \
		if [ -s test/expected/$$name.err.tmp ]; then \
			mv test/expected/$$name.err.tmp test/expected/$$name.err; \
		else \
			rm -f test/expected/$$name.err.tmp; \
		fi; \
		echo "Generated: $$name"; \
	done
	


clean:
	rm -f /tmp/fm_*.out /tmp/fm_*.err
