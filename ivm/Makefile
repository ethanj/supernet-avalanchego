# SuperNet I-VM Protocol Buffer Makefile
# This Makefile provides targets for building, testing, and releasing I-VM protocol buffers

.PHONY: all clean lint generate test compatibility release help

# Default target
all: lint generate test

# Help target
help:
	@echo "SuperNet I-VM Protocol Buffer Build System"
	@echo ""
	@echo "Available targets:"
	@echo "  all          - Run lint, generate, and test (default)"
	@echo "  lint         - Run buf lint on protocol buffer files"
	@echo "  generate     - Generate code for all languages"
	@echo "  test         - Run compatibility tests"
	@echo "  compatibility - Run compatibility tests (alias for test)"
	@echo "  release      - Create release artifacts"
	@echo "  clean        - Clean generated files"
	@echo "  help         - Show this help message"

# Check if buf is installed
check-buf:
	@which buf > /dev/null || (echo "Error: buf is not installed. Please install buf first." && exit 1)

# Lint protocol buffer files
lint: check-buf
	@echo "🔍 Linting protocol buffer files..."
	buf lint

# Generate code for all languages
generate: check-buf
	@echo "🔨 Generating code for all languages..."
	./scripts/codegen.sh

# Alias for generate
proto-gen: generate

# Run compatibility tests
test: generate
	@echo "🧪 Running compatibility tests..."
	./scripts/test-compatibility.sh

# Alias for test
compatibility: test

# Create release artifacts
release: test
	@echo "📦 Creating release artifacts..."
	./scripts/release.sh

# Clean generated files
clean:
	@echo "🧹 Cleaning generated files..."
	rm -rf gen/
	rm -rf releases/
	rm -f COMPATIBILITY_REPORT.md
	rm -f tests/coverage.out
	rm -f tests/coverage.html
	rm -f tests/benchmark_results.txt

# Development targets
dev-setup:
	@echo "🔧 Setting up development environment..."
	@which buf > /dev/null || (echo "Installing buf..." && \
		if [[ "$$OSTYPE" == "darwin"* ]]; then \
			if command -v brew &> /dev/null; then \
				brew install bufbuild/buf/buf; \
			else \
				echo "Please install Homebrew first or install buf manually"; \
				exit 1; \
			fi; \
		elif [[ "$$OSTYPE" == "linux-gnu"* ]]; then \
			curl -sSL "https://github.com/bufbuild/buf/releases/latest/download/buf-$$(uname -s)-$$(uname -m)" -o /tmp/buf && \
			chmod +x /tmp/buf && \
			sudo mv /tmp/buf /usr/local/bin/buf; \
		else \
			echo "Unsupported OS. Please install buf manually."; \
			exit 1; \
		fi)

# Continuous integration targets
ci-lint: check-buf
	buf lint --error-format=json

ci-generate: check-buf
	buf generate
	@echo "Checking for uncommitted generated files..."
	@if [ -n "$$(git status --porcelain gen/)" ]; then \
		echo "Error: Generated files are not up to date. Please run 'make generate' and commit the changes."; \
		git status --porcelain gen/; \
		exit 1; \
	fi

ci-test: ci-generate
	cd tests && go test -v -race -coverprofile=coverage.out ./...
	cd tests && go tool cover -func=coverage.out

# Docker targets
docker-build:
	@echo "🐳 Building Docker image for I-VM development..."
	docker build -t supernet/ivm-dev:latest -f Dockerfile.dev .

docker-test: docker-build
	@echo "🐳 Running tests in Docker..."
	docker run --rm -v $$(pwd):/workspace supernet/ivm-dev:latest make test

# Version and release management
version:
	@echo "I-VM Protocol Buffer Version: v0.9.0"
	@echo "Generated on: $$(date)"
	@if command -v buf &> /dev/null; then \
		echo "Buf version: $$(buf --version)"; \
	fi

# Validate release
validate-release:
	@echo "🔍 Validating release artifacts..."
	@if [ ! -d "releases/" ]; then \
		echo "Error: No release directory found. Run 'make release' first."; \
		exit 1; \
	fi
	@echo "Release validation completed successfully."

# Install generated packages locally (for development)
install-go:
	@echo "📦 Installing Go packages locally..."
	cd gen/go && go mod tidy && go install ./...

install-npm:
	@echo "📦 Installing npm packages locally..."
	cd gen/typescript && npm install && npm run build

install-cargo:
	@echo "📦 Installing Rust packages locally..."
	cd gen/rust && cargo build --release

# Format protocol buffer files
format: check-buf
	buf format -w

# Breaking change detection
breaking: check-buf
	@if [ -d "../v0.8" ]; then \
		echo "🔍 Checking for breaking changes..."; \
		buf breaking --against ../v0.8; \
	else \
		echo "⚠️  No previous version found for breaking change detection"; \
	fi

# Generate documentation
docs: generate
	@echo "📚 Generating documentation..."
	@if [ -d "gen/docs" ]; then \
		echo "Documentation generated in gen/docs/"; \
		ls -la gen/docs/; \
	else \
		echo "No documentation generated. Check buf.gen.yaml configuration."; \
	fi

# Benchmark tests
benchmark: generate
	@echo "⚡ Running benchmark tests..."
	cd tests && go test -bench=. -benchmem -run=^$$ > benchmark_results.txt
	@echo "Benchmark results saved to tests/benchmark_results.txt"

# Security scan (if available)
security-scan:
	@echo "🔒 Running security scan..."
	@if command -v gosec &> /dev/null; then \
		cd tests && gosec ./...; \
	else \
		echo "gosec not found. Install with: go install github.com/securecodewarrior/gosec/v2/cmd/gosec@latest"; \
	fi

# Update dependencies
update-deps:
	@echo "📦 Updating dependencies..."
	cd tests && go get -u ./... && go mod tidy
	@if [ -f "gen/typescript/package.json" ]; then \
		cd gen/typescript && npm update; \
	fi
	@if [ -f "gen/rust/Cargo.toml" ]; then \
		cd gen/rust && cargo update; \
	fi
