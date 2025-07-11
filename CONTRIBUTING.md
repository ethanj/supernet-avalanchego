# Contributing to SuperNet

Thank you for your interest in contributing to SuperNet! This guide will help you get started with contributing to our enterprise blockchain infrastructure project.

## 🎯 Ways to Contribute

- **🐛 Bug Reports**: Help us identify and fix issues
- **✨ Feature Requests**: Suggest new functionality
- **📝 Documentation**: Improve guides and references
- **💻 Code Contributions**: Submit bug fixes and new features
- **🧪 Testing**: Help improve test coverage and quality
- **🎨 UI/UX**: Enhance user interfaces and experience
- **🔍 Security**: Report vulnerabilities responsibly

## 🚀 Getting Started

### Prerequisites

- **Node.js** 18.0.0 or higher
- **Git** for version control
- **Docker** for local development
- **GitHub Account** for pull requests

### Development Setup

1. **Fork the Repository**

   ```bash
   # Fork on GitHub, then clone your fork
   git clone https://github.com/YOUR_USERNAME/supernet-monorepo.git
   cd supernet-monorepo
   ```

2. **Install Dependencies**

   ```bash
   npm install
   ```

3. **Set Up Development Environment**

   ```bash
   # Start the complete development stack
   npm run deploy:stack
   
   # Verify everything works
   npm run validate:deployment
   ```

4. **Create Feature Branch**

   ```bash
   git checkout -b feature/your-feature-name
   ```

## 📋 Development Guidelines

### Code Standards

#### General Principles

- **Clean Code**: Write self-documenting, readable code
- **SOLID Principles**: Follow object-oriented design principles
- **DRY**: Don't repeat yourself
- **YAGNI**: You aren't gonna need it
- **KISS**: Keep it simple, stupid

#### File and Function Limits

- **Files**: Maximum 400 lines per file
- **Functions**: Maximum 40 lines per function (excluding comments and try/catch)
- **Classes**: Single responsibility principle
- **Modules**: Clear separation of concerns

#### TypeScript/JavaScript Standards

```typescript
// ✅ Good: Clear, typed, documented
/**
 * Validates an Ethereum address format
 * @param address - The address to validate
 * @returns True if address is valid
 */
function validateAddress(address: string): boolean {
    return /^0x[a-fA-F0-9]{40}$/.test(address);
}

// ❌ Bad: Unclear, untyped, undocumented
function check(addr) {
    return addr.match(/^0x[a-fA-F0-9]{40}$/);
}
```

#### Solidity Standards

```solidity
// ✅ Good: Clear naming, proper documentation
/**
 * @title KeyValueManager
 * @dev Manages key-value pairs with role-based access control
 */
contract KeyValueManager is AccessControl, Pausable {
    /// @dev Emitted when a key-value pair is set
    event KeySet(bytes32 indexed key, bytes value, address indexed setter);
    
    /**
     * @dev Sets a key-value pair
     * @param key The key to set
     * @param value The value to associate with the key
     */
    function set(bytes32 key, bytes value) external onlyRole(WRITER_ROLE) {
        // Implementation
    }
}
```

### Documentation Standards

#### Code Documentation

- **JSDoc**: All public functions must have JSDoc comments
- **Inline Comments**: Explain complex logic and business rules
- **README Files**: Each major directory should have a README
- **API Documentation**: Keep API docs up to date

#### Example Documentation

```typescript
/**
 * Robust contract wrapper with automatic retry and error handling
 * 
 * @example
 * ```typescript
 * const wrapper = new RobustContractWrapper(
 *   contractAddress,
 *   abi,
 *   provider,
 *   signer
 * );
 * 
 * const receipt = await wrapper.write('set', [key, value]);
 * ```
 */
class RobustContractWrapper {
    /**
     * Execute a write operation with automatic retry
     * @param method - Contract method name
     * @param args - Method arguments
     * @param options - Transaction options
     * @returns Transaction receipt
     * @throws {SuperNetError} When operation fails after retries
     */
    async write(method: string, args: any[], options?: TransactionOptions): Promise<TransactionReceipt> {
        // Implementation
    }
}
```

### Testing Requirements

#### Test Coverage

- **Minimum Coverage**: 95% for new code
- **Unit Tests**: Test individual functions and classes
- **Integration Tests**: Test component interactions
- **End-to-End Tests**: Test complete user workflows

#### Test Structure

```typescript
describe('RobustContractWrapper', () => {
    let wrapper: RobustContractWrapper;
    let mockProvider: MockProvider;
    
    beforeEach(async () => {
        // Setup test environment
        mockProvider = new MockProvider();
        wrapper = new RobustContractWrapper(
            CONTRACT_ADDRESS,
            ABI,
            mockProvider,
            mockSigner
        );
    });
    
    describe('write operations', () => {
        it('should execute successful transactions', async () => {
            // Arrange
            const key = ethers.keccak256(ethers.toUtf8Bytes('test-key'));
            const value = ethers.toUtf8Bytes('test-value');
            
            // Act
            const receipt = await wrapper.write('set', [key, value]);
            
            // Assert
            expect(receipt.status).to.equal(1);
            expect(receipt.transactionHash).to.be.a('string');
        });
        
        it('should retry failed transactions', async () => {
            // Test retry logic
        });
        
        it('should handle gas estimation failures', async () => {
            // Test error handling
        });
    });
});
```

### Git Workflow

#### Commit Message Format

Use conventional commits format:

```
type(scope): description

[optional body]

[optional footer]
```

**Types**:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks

**Examples**:
```
feat(smart-contracts): add batch operations to KeyValueManager

- Implement batchSet function for multiple key-value pairs
- Add gas optimization for bulk operations
- Include comprehensive error handling

Closes #123
```

```
fix(faucet): resolve rate limiting edge case

Fix issue where rate limiting wasn't properly reset after cooldown period.

Fixes #456
```

#### Branch Naming

- `feature/description` - New features
- `fix/description` - Bug fixes
- `docs/description` - Documentation updates
- `refactor/description` - Code refactoring
- `test/description` - Test improvements

## 🔄 Pull Request Process

### Before Submitting

1. **Run Tests**

   ```bash
   # Run all tests
   npm test
   
   # Check test coverage
   npm run test:coverage
   
   # Run linting
   npm run lint
   
   # Validate deployment
   npm run validate:deployment
   ```

2. **Update Documentation**

   - Update README if needed
   - Add/update API documentation
   - Include code examples
   - Update changelog

3. **Self-Review**

   - Review your own code first
   - Check for console.log statements
   - Ensure proper error handling
   - Verify test coverage

### Pull Request Template

```markdown
## Description

Brief description of changes and motivation.

## Type of Change

- [ ] Bug fix (non-breaking change which fixes an issue)
- [ ] New feature (non-breaking change which adds functionality)
- [ ] Breaking change (fix or feature that would cause existing functionality to not work as expected)
- [ ] Documentation update

## Testing

- [ ] Unit tests pass
- [ ] Integration tests pass
- [ ] Manual testing completed
- [ ] Test coverage maintained/improved

## Checklist

- [ ] Code follows project style guidelines
- [ ] Self-review completed
- [ ] Documentation updated
- [ ] Tests added/updated
- [ ] No breaking changes (or clearly documented)
```

### Review Process

1. **Automated Checks**: CI/CD pipeline runs tests and checks
2. **Code Review**: At least one maintainer reviews the code
3. **Testing**: Reviewers test the changes locally
4. **Approval**: Maintainer approves the pull request
5. **Merge**: Changes are merged into main branch

## 🐛 Bug Reports

### Before Reporting

1. **Search Existing Issues**: Check if the bug is already reported
2. **Reproduce the Bug**: Ensure you can consistently reproduce it
3. **Test Latest Version**: Verify the bug exists in the latest version

### Bug Report Template

```markdown
## Bug Description

Clear and concise description of the bug.

## Steps to Reproduce

1. Go to '...'
2. Click on '...'
3. Scroll down to '...'
4. See error

## Expected Behavior

What you expected to happen.

## Actual Behavior

What actually happened.

## Environment

- OS: [e.g., macOS 12.0]
- Node.js: [e.g., 18.0.0]
- SuperNet Version: [e.g., 1.0.0]
- Browser: [e.g., Chrome 96.0]

## Additional Context

Add any other context about the problem here.

## Logs

```
Include relevant logs here
```
```

## ✨ Feature Requests

### Feature Request Template

```markdown
## Feature Description

Clear and concise description of the feature.

## Problem Statement

What problem does this feature solve?

## Proposed Solution

Describe your proposed solution.

## Alternatives Considered

Describe alternative solutions you've considered.

## Additional Context

Add any other context or screenshots about the feature request.

## Implementation Notes

Any technical considerations or implementation ideas.
```

## 🔒 Security

### Reporting Vulnerabilities

**DO NOT** create public issues for security vulnerabilities.

Instead:

1. **Email**: Send details to security@supernet.dev
2. **Include**: Detailed description and reproduction steps
3. **Wait**: Allow time for investigation and fix
4. **Disclosure**: Coordinate public disclosure timing

### Security Guidelines

- **Input Validation**: Always validate and sanitize inputs
- **Access Control**: Implement proper authorization checks
- **Error Handling**: Don't expose sensitive information in errors
- **Dependencies**: Keep dependencies updated
- **Secrets**: Never commit secrets or private keys

## 🏆 Recognition

### Contributors

All contributors are recognized in:

- **README**: Contributors section
- **Releases**: Release notes mention contributors
- **Discord**: Special contributor role
- **NFT**: Contributor NFT for significant contributions

### Contribution Types

- **Code**: Bug fixes, features, optimizations
- **Documentation**: Guides, API docs, examples
- **Testing**: Test cases, bug reports, QA
- **Design**: UI/UX improvements, graphics
- **Community**: Support, tutorials, advocacy

## 📞 Getting Help

### Support Channels

- **GitHub Discussions**: General questions and discussions
- **Discord**: Real-time community support
- **GitHub Issues**: Bug reports and feature requests
- **Email**: Direct contact for sensitive issues

### Maintainers

- **@ethanj**: Project lead and architecture
- **@contributor1**: Smart contracts and security
- **@contributor2**: Frontend and user experience

---

**Thank you for contributing to SuperNet!** 🎉

*Together, we're building the future of enterprise blockchain infrastructure.*
