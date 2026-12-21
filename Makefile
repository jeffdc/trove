.PHONY: help test check format fix lint build install install-tool clean all ci done-checks

help:
	@echo "Available targets:"
	@echo "  test      - Run pytest test suite"
	@echo "  check     - Run ruff and mypy checks"
	@echo "  format    - Format code with ruff"
	@echo "  fix       - Auto-fix ruff issues"
	@echo "  lint      - Alias for 'check'"
	@echo "  build     - Build the package"
	@echo "  install   - Create or update .venv from uv.lock (uv sync)"
	@echo "  install-tool - Install the trove command for real use from committed main (uv tool)"
	@echo "  clean     - Remove build artifacts"
	@echo "  all       - Run format, check, and test"
	@echo "  ci        - Run full CI pipeline (check + test)"
	@echo "  done-checks - Checks to pass before finishing work (check + test)"

test:
	uv run pytest tests/ -v

check:
	uv run ruff check src tests
	uv run mypy src/trove

format:
	uv run ruff format src tests

fix:
	uv run ruff check src tests --fix

lint: check

build:
	uv build

install:
	uv sync

# The trove command you run day to day: committed main only, in its own uv tool environment.
# Rerun after committing to pick up changes (--reinstall, because the version number never changes).
install-tool:
	uv tool install --reinstall --python 3.14 "trove @ git+file://$(CURDIR)@main"

clean:
	rm -rf build/ dist/ *.egg-info .pytest_cache .mypy_cache
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.pyc" -delete 2>/dev/null || true

all: format check test

ci: check test

done-checks: check test
