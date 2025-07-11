# SuperNet Blockscout Theming Guide

This document describes the custom theming and branding applied to the SuperNet Blockscout block explorer.

## Overview

The SuperNet Blockscout explorer features custom branding that reflects the SuperNet identity while maintaining excellent usability and accessibility.

## Color Palette

### Primary Colors
- **Primary Blue**: `#1a73e8` - Main brand color for buttons, links, and highlights
- **Secondary Green**: `#34a853` - Success states, KV precompile indicators
- **Accent Yellow**: `#fbbc04` - Warnings, badges, and accent elements

### Neutral Colors
- **Dark**: `#202124` - Text and dark backgrounds
- **Light**: `#f8f9fa` - Light backgrounds and cards
- **Border**: `#dadce0` - Borders and dividers
- **Text**: `#3c4043` - Primary text color
- **Text Light**: `#5f6368` - Secondary text color

## Logo Assets

### Main Logo (`supernet_logo.svg`)
- **Dimensions**: 200x60px
- **Usage**: Header navigation, main branding
- **Features**: 
  - Animated network nodes showing data flow
  - SuperNet text with gradient
  - Version badge
  - "KV Chain Explorer" subtitle

### Footer Logo (`supernet_logo_footer.svg`)
- **Dimensions**: 120x30px
- **Usage**: Footer branding
- **Features**:
  - Compact network icon
  - Simplified SuperNet text
  - Optimized for small sizes

## Custom Styling Features

### Navigation
- Custom navbar with SuperNet branding
- Automatic "KV Chain Explorer" subtitle
- Hover effects with brand colors
- Responsive design for mobile devices

### Cards and Components
- Rounded corners (8px border-radius)
- Subtle shadows for depth
- Brand-colored headers
- Hover animations

### KV Precompile Specific Styling

#### Contract Address Highlighting
```css
.contract-address[data-address="0x0300000000000000000000000000000000000000"] {
  background-color: rgba(52, 168, 83, 0.1);
  border: 1px solid var(--supernet-secondary);
  border-radius: 4px;
  padding: 0.25rem;
}
```

#### Transaction Type Badges
- **Set Operations**: Blue (`#1a73e8`)
- **Get Operations**: Green (`#34a853`)
- **Delete Operations**: Red (`#ea4335`)
- **Exists Operations**: Yellow (`#fbbc04`)
- **Keys Operations**: Purple (`#9c27b0`)

#### Event Log Styling
```css
.event-log-kv {
  border-left: 4px solid var(--supernet-secondary);
  background-color: rgba(52, 168, 83, 0.05);
}
```

### Statistics Cards
- Gradient backgrounds using brand colors
- Clean typography with proper hierarchy
- Responsive layout for different screen sizes

### Search Interface
- Rounded search bar (25px border-radius)
- Focus states with brand color highlights
- Consistent button styling

## Accessibility Features

### Color Contrast
- All color combinations meet WCAG AA standards
- High contrast mode support for users with visual impairments
- Proper focus indicators for keyboard navigation

### Screen Reader Support
- Semantic HTML structure
- ARIA labels where appropriate
- Screen reader only text for important context

### Responsive Design
- Mobile-first approach
- Breakpoints for tablet and desktop
- Touch-friendly interface elements

## Dark Mode Support

The theme includes automatic dark mode detection and styling:

```css
@media (prefers-color-scheme: dark) {
  :root {
    --supernet-light: #202124;
    --supernet-dark: #f8f9fa;
    --supernet-text: #e8eaed;
    --supernet-text-light: #9aa0a6;
    --supernet-border: #3c4043;
  }
}
```

## Animation and Interactions

### Loading States
- Custom spinner with brand colors
- Fade-in animations for content
- Slide-in animations for navigation

### Hover Effects
- Subtle color transitions
- Scale effects for interactive elements
- Consistent timing (0.3s ease-out)

### Data Flow Animation
- Animated network nodes in the logo
- Moving data points showing connectivity
- Continuous loop with staggered timing

## Footer Customization

### Custom Footer Content
- "Powered by SuperNet | KV Precompile Explorer" message
- Links to SuperNet documentation
- GitHub repository link
- Discord community link

### Footer Links
```css
.footer::after {
  content: "Powered by SuperNet | KV Precompile Explorer";
  display: block;
  text-align: center;
  margin-top: 1rem;
  padding-top: 1rem;
  border-top: 1px solid #444;
}
```

## Implementation Files

### CSS Files
- **Main Styling**: [`compose/blockscout/custom.css`](../../../compose/blockscout/custom.css)
- **Logo Assets**: [`compose/blockscout/logos/`](../../../compose/blockscout/logos/)

### Configuration
- **Docker Compose**: [`compose/blockscout.yaml`](../../../compose/blockscout.yaml)
- **Environment Variables**: Configured for SuperNet branding

## Customization Guide

### Changing Colors
1. Update CSS custom properties in `:root` selector
2. Ensure color contrast ratios remain accessible
3. Test in both light and dark modes

### Adding New Logos
1. Create SVG files for scalability
2. Optimize for web delivery
3. Include both light and dark variants
4. Update Docker volume mounts

### Modifying Layout
1. Follow existing component patterns
2. Maintain responsive design principles
3. Test across different screen sizes
4. Ensure accessibility standards

## Browser Support

### Supported Browsers
- Chrome 90+
- Firefox 88+
- Safari 14+
- Edge 90+

### Progressive Enhancement
- Core functionality works in older browsers
- Enhanced features for modern browsers
- Graceful degradation for unsupported features

## Performance Considerations

### Optimization Techniques
- CSS custom properties for consistent theming
- Minimal external dependencies
- Optimized SVG assets
- Efficient CSS selectors

### Loading Performance
- Critical CSS inlined
- Non-critical styles loaded asynchronously
- Compressed assets
- Browser caching headers

## Maintenance

### Regular Updates
- Monitor Blockscout updates for theme compatibility
- Update brand assets as needed
- Maintain accessibility standards
- Test across supported browsers

### Version Control
- Track theme changes in git
- Document breaking changes
- Maintain backwards compatibility where possible

## Support

For theming issues or customization requests:
1. Check this documentation first
2. Review the CSS files for implementation details
3. Test changes in a development environment
4. Submit issues or pull requests to the repository

## Future Enhancements

### Planned Features
- Additional animation effects
- Enhanced mobile experience
- More KV precompile specific visualizations
- Integration with SuperNet metrics

### Community Contributions
- Theme variations for different use cases
- Additional logo formats
- Accessibility improvements
- Performance optimizations
