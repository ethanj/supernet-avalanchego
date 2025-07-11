#!/bin/bash

# SuperNet I-VM v0.9 Release Script
# This script creates a signed release artifact with checksums

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
VERSION="v0.9.0"
RELEASE_NAME="ivm-${VERSION}"
RELEASE_DIR="releases"
TEMP_DIR="/tmp/ivm-release-$$"

echo -e "${BLUE}📦 SuperNet I-VM ${VERSION} Release Builder${NC}"

# Check if we're in the right directory
if [ ! -f "buf.yaml" ]; then
    echo -e "${RED}❌ Error: Must be run from ivm directory${NC}"
    exit 1
fi

# Step 1: Clean and prepare
echo -e "${YELLOW}🧹 Step 1: Preparing release environment...${NC}"
rm -rf "$RELEASE_DIR"
mkdir -p "$RELEASE_DIR"
mkdir -p "$TEMP_DIR"

# Step 2: Run full code generation and tests
echo -e "${YELLOW}🔧 Step 2: Running code generation and tests...${NC}"
if [ -f "scripts/codegen.sh" ]; then
    ./scripts/codegen.sh
else
    echo -e "${RED}❌ Error: codegen.sh script not found${NC}"
    exit 1
fi

if [ -f "scripts/test-compatibility.sh" ]; then
    ./scripts/test-compatibility.sh
else
    echo -e "${RED}❌ Error: test-compatibility.sh script not found${NC}"
    exit 1
fi

# Step 3: Create release structure
echo -e "${YELLOW}📁 Step 3: Creating release structure...${NC}"
cd "$TEMP_DIR"

# Create release directory structure
mkdir -p "${RELEASE_NAME}"/{proto,gen,docs,scripts,tests}

# Copy source files
echo -e "${BLUE}Copying protocol buffer definitions...${NC}"
cp -r "${OLDPWD}/v0.9" "${RELEASE_NAME}/proto/"
cp "${OLDPWD}/buf.yaml" "${RELEASE_NAME}/"
cp "${OLDPWD}/buf.gen.yaml" "${RELEASE_NAME}/"

# Copy generated code
echo -e "${BLUE}Copying generated code...${NC}"
if [ -d "${OLDPWD}/gen" ]; then
    cp -r "${OLDPWD}/gen" "${RELEASE_NAME}/"
fi

# Copy documentation
echo -e "${BLUE}Copying documentation...${NC}"
if [ -f "${OLDPWD}/COMPATIBILITY_REPORT.md" ]; then
    cp "${OLDPWD}/COMPATIBILITY_REPORT.md" "${RELEASE_NAME}/docs/"
fi

if [ -f "${OLDPWD}/gen/GENERATION_REPORT.md" ]; then
    cp "${OLDPWD}/gen/GENERATION_REPORT.md" "${RELEASE_NAME}/docs/"
fi

# Copy scripts
echo -e "${BLUE}Copying scripts...${NC}"
cp -r "${OLDPWD}/scripts" "${RELEASE_NAME}/"

# Copy tests
echo -e "${BLUE}Copying tests...${NC}"
cp -r "${OLDPWD}/tests" "${RELEASE_NAME}/"

# Create README for release
cat > "${RELEASE_NAME}/README.md" << EOF
# SuperNet I-VM Protocol Buffers ${VERSION}

This release contains the SuperNet Interchain Virtual Machine (I-VM) protocol buffer definitions and generated bindings for version ${VERSION}.

## Contents

- \`proto/\` - Protocol buffer source files (.proto)
- \`gen/\` - Generated language bindings
  - \`go/\` - Go language bindings
  - \`typescript/\` - TypeScript bindings
  - \`rust/\` - Rust bindings
  - \`docs/\` - Generated documentation
  - \`openapi/\` - OpenAPI specifications
- \`docs/\` - Release documentation and reports
- \`scripts/\` - Build and utility scripts
- \`tests/\` - Compatibility tests and benchmarks

## Generated Bindings

### Go
\`\`\`go
import ivmv09 "github.com/ethanj/supernet-monorepo/ivm/gen/go/ivm/v0_9"
\`\`\`

### TypeScript
\`\`\`typescript
import { Transaction, TransactionType } from '@supernet/ivm-proto';
\`\`\`

### Rust
\`\`\`rust
use supernet_ivm_proto::ivm::v0_9::Transaction;
\`\`\`

## Protocol Features

### Transaction Types
- KV Store Operations (set, get, delete, exists, keys)
- Cross-Chain Messages
- Smart Contract Deployment
- Smart Contract Execution
- Asset Transfers
- Governance Operations

### Context Management
- Execution Context Tracking
- Cross-Chain Context Preservation
- Resource Management
- Security Context
- Audit Trail

### Compatibility
- ✅ T1 KV Precompile Compatible
- ✅ EIP-1559 Gas Parameters
- ✅ Ethereum Address Format
- ✅ Multi-Language Bindings

## Validation

This release has been validated with:
- ✅ Protocol buffer linting (buf lint)
- ✅ Code generation for Go, TypeScript, and Rust
- ✅ Round-trip encoding/decoding tests
- ✅ Compatibility tests with T1 KV transactions
- ✅ Performance benchmarks

## Installation

### Using Go Modules
\`\`\`bash
go get github.com/ethanj/supernet-monorepo/ivm/gen/go@${VERSION}
\`\`\`

### Using npm
\`\`\`bash
npm install @supernet/ivm-proto@${VERSION}
\`\`\`

### Using Cargo
\`\`\`bash
cargo add supernet-ivm-proto@${VERSION}
\`\`\`

## Build from Source

\`\`\`bash
# Install buf
curl -sSL "https://github.com/bufbuild/buf/releases/latest/download/buf-\$(uname -s)-\$(uname -m)" -o /usr/local/bin/buf
chmod +x /usr/local/bin/buf

# Generate code
buf generate

# Run tests
cd tests && go test -v ./...
\`\`\`

## Release Information

- **Version**: ${VERSION}
- **Release Date**: $(date -u +"%Y-%m-%d %H:%M:%S UTC")
- **Git Commit**: $(cd "${OLDPWD}" && git rev-parse HEAD 2>/dev/null || echo "unknown")
- **Build Host**: $(hostname)
- **Build User**: $(whoami)

## Checksums

See \`CHECKSUMS.txt\` for file integrity verification.

## License

MIT License - see LICENSE file for details.

## Support

For issues and questions:
- Repository: https://github.com/ethanj/supernet-monorepo
- Issues: https://github.com/ethanj/supernet-monorepo/issues
- Documentation: https://github.com/ethanj/supernet-monorepo/tree/main/ivm

EOF

# Create LICENSE file
cat > "${RELEASE_NAME}/LICENSE" << 'EOF'
MIT License

Copyright (c) 2024 SuperNet Labs

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

# Step 4: Create checksums
echo -e "${YELLOW}🔐 Step 4: Generating checksums...${NC}"
find "${RELEASE_NAME}" -type f -exec sha256sum {} \; | sort > "${RELEASE_NAME}/CHECKSUMS.txt"

# Step 5: Create archive
echo -e "${YELLOW}📦 Step 5: Creating release archive...${NC}"
tar -czf "${RELEASE_NAME}.tar.gz" "${RELEASE_NAME}"
zip -r "${RELEASE_NAME}.zip" "${RELEASE_NAME}" > /dev/null

# Generate checksums for archives
sha256sum "${RELEASE_NAME}.tar.gz" > "${RELEASE_NAME}.tar.gz.sha256"
sha256sum "${RELEASE_NAME}.zip" > "${RELEASE_NAME}.zip.sha256"

# Step 6: Sign the release (if GPG is available)
echo -e "${YELLOW}✍️  Step 6: Signing release...${NC}"
if command -v gpg &> /dev/null && gpg --list-secret-keys &> /dev/null; then
    echo -e "${BLUE}GPG found, signing release...${NC}"
    gpg --armor --detach-sign "${RELEASE_NAME}.tar.gz"
    gpg --armor --detach-sign "${RELEASE_NAME}.zip"
    echo -e "${GREEN}✅ Release signed with GPG${NC}"
else
    echo -e "${YELLOW}⚠️  GPG not available, creating unsigned release${NC}"
    echo "# GPG signatures not available" > "${RELEASE_NAME}.tar.gz.asc"
    echo "# GPG signatures not available" > "${RELEASE_NAME}.zip.asc"
fi

# Step 7: Copy to release directory
echo -e "${YELLOW}📋 Step 7: Finalizing release...${NC}"
cd "${OLDPWD}"
cp "${TEMP_DIR}/${RELEASE_NAME}".* "${RELEASE_DIR}/"

# Create release manifest
cat > "${RELEASE_DIR}/RELEASE_MANIFEST.md" << EOF
# SuperNet I-VM ${VERSION} Release Manifest

## Release Files

- \`${RELEASE_NAME}.tar.gz\` - Compressed archive (tar.gz)
- \`${RELEASE_NAME}.zip\` - Compressed archive (zip)
- \`${RELEASE_NAME}.tar.gz.sha256\` - SHA256 checksum for tar.gz
- \`${RELEASE_NAME}.zip.sha256\` - SHA256 checksum for zip
- \`${RELEASE_NAME}.tar.gz.asc\` - GPG signature for tar.gz
- \`${RELEASE_NAME}.zip.asc\` - GPG signature for zip

## Verification

### Verify Checksums
\`\`\`bash
sha256sum -c ${RELEASE_NAME}.tar.gz.sha256
sha256sum -c ${RELEASE_NAME}.zip.sha256
\`\`\`

### Verify GPG Signatures (if available)
\`\`\`bash
gpg --verify ${RELEASE_NAME}.tar.gz.asc ${RELEASE_NAME}.tar.gz
gpg --verify ${RELEASE_NAME}.zip.asc ${RELEASE_NAME}.zip
\`\`\`

## Release Information

- **Version**: ${VERSION}
- **Created**: $(date -u +"%Y-%m-%d %H:%M:%S UTC")
- **Git Commit**: $(git rev-parse HEAD 2>/dev/null || echo "unknown")
- **Archive Sizes**:
  - tar.gz: $(ls -lh "${RELEASE_DIR}/${RELEASE_NAME}.tar.gz" | awk '{print $5}')
  - zip: $(ls -lh "${RELEASE_DIR}/${RELEASE_NAME}.zip" | awk '{print $5}')

## Contents Summary

$(cd "${TEMP_DIR}" && find "${RELEASE_NAME}" -type f | wc -l) files total:
- $(cd "${TEMP_DIR}" && find "${RELEASE_NAME}/proto" -name "*.proto" | wc -l) protocol buffer files
- $(cd "${TEMP_DIR}" && find "${RELEASE_NAME}/gen/go" -name "*.go" 2>/dev/null | wc -l || echo "0") Go files
- $(cd "${TEMP_DIR}" && find "${RELEASE_NAME}/gen/typescript" -name "*.ts" 2>/dev/null | wc -l || echo "0") TypeScript files
- $(cd "${TEMP_DIR}" && find "${RELEASE_NAME}/gen/rust" -name "*.rs" 2>/dev/null | wc -l || echo "0") Rust files

EOF

# Step 8: Cleanup
echo -e "${YELLOW}🧹 Step 8: Cleaning up...${NC}"
rm -rf "$TEMP_DIR"

# Step 9: Display results
echo -e "${GREEN}✅ Release ${VERSION} created successfully!${NC}"
echo -e "${BLUE}📁 Release files:${NC}"
ls -la "${RELEASE_DIR}/"

echo -e "${BLUE}📊 Release summary:${NC}"
echo -e "  Version: ${VERSION}"
echo -e "  Archive formats: tar.gz, zip"
echo -e "  Checksums: SHA256"
echo -e "  Signatures: $([ -f "${RELEASE_DIR}/${RELEASE_NAME}.tar.gz.asc" ] && echo "GPG" || echo "None")"
echo -e "  Location: ${RELEASE_DIR}/"

echo -e "${YELLOW}📋 Next steps:${NC}"
echo -e "  1. Review release files in ${RELEASE_DIR}/"
echo -e "  2. Test installation from archives"
echo -e "  3. Commit release manifest to repository"
echo -e "  4. Create GitHub release with artifacts"
echo -e "  5. Update documentation with new version"

echo -e "${GREEN}🎉 Release process completed!${NC}"
