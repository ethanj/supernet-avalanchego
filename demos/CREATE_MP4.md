# Creating SuperNet Demo MP4

This document provides instructions for creating the actual MP4 demo video.

## Prerequisites

- `asciinema` installed: `pip install asciinema`
- `agg` installed: `npm install -g @asciinema/agg`
- Or `ffmpeg` for video conversion
- Screen recording software (OBS, QuickTime, etc.)

## Method 1: Convert Asciinema to MP4

```bash
# Record terminal session
asciinema rec demos/phase1-faucet.cast --title "SuperNet Phase 1 Demo"

# Run the interactive demo
./demos/interactive_demo.sh

# Stop recording (Ctrl+C)

# Convert to MP4
agg demos/phase1-faucet.cast demos/phase1-faucet.mp4
```

## Method 2: Screen Recording

1. **Setup Environment**
   ```bash
   ./scripts/start_demo.sh
   ```

2. **Start Screen Recording**
   - **macOS**: QuickTime Player → File → New Screen Recording
   - **Windows**: Xbox Game Bar (Win+G)
   - **Linux**: OBS Studio or SimpleScreenRecorder

3. **Follow Demo Script**
   ```bash
   ./demos/interactive_demo.sh
   ```

4. **Export Video**
   - Format: MP4 (H.264)
   - Resolution: 1920x1080
   - Frame Rate: 30fps
   - Duration: ~15 minutes

## Method 3: Automated Video Generation

```bash
# Create automated demo recording
./scripts/generate_demo_artifacts.sh video

# This will:
# 1. Start LocalNet
# 2. Record terminal session
# 3. Execute demo commands
# 4. Generate MP4 output
# 5. Clean up environment
```

## Demo Script Outline

### Introduction (30 seconds)
- SuperNet logo and title
- Brief overview of capabilities
- Demo agenda

### LocalNet Startup (2 minutes)
- Show `./scripts/start_demo.sh` execution
- Display service health checks
- Show all 5 validators starting

### Faucet Demonstration (3 minutes)
- Navigate to http://localhost:3000
- Request test AVAX
- Show transaction confirmation
- Display balance update

### KV Precompile Operations (5 minutes)
- Show RPC calls to KV precompile
- Demonstrate set/get/delete operations
- Display gas usage and execution times
- Show operation results

### Block Explorer Tour (3 minutes)
- Navigate to http://localhost:4000
- Show recent transactions
- Visit KV precompile contract page
- Highlight custom SuperNet branding

### Performance Monitoring (2 minutes)
- Open Prometheus (http://localhost:9090)
- Show key metrics queries
- Open Grafana (http://localhost:3001)
- Display performance dashboards

### Conclusion (30 seconds)
- Summary of demonstrated features
- Performance achievements
- Next steps and resources

## Video Specifications

- **Resolution**: 1920x1080 (Full HD)
- **Frame Rate**: 30fps
- **Bitrate**: 5-10 Mbps
- **Audio**: 128kbps AAC (if narrated)
- **Duration**: 15-20 minutes maximum
- **File Size**: <500MB target

## Quality Guidelines

1. **Visual Quality**
   - Clear, readable terminal text
   - Smooth transitions between screens
   - Consistent window sizing
   - Professional appearance

2. **Content Quality**
   - Follow demo script precisely
   - Show actual results, not simulated
   - Include error handling examples
   - Demonstrate real performance

3. **Technical Quality**
   - Stable frame rate
   - Clear audio (if narrated)
   - Proper color representation
   - Optimized file size

## Publishing

Once created, the MP4 should be:

1. **Validated**: Ensure all demo steps work correctly
2. **Reviewed**: Technical and content review
3. **Optimized**: Compressed for web delivery
4. **Published**: Added to repository and releases
5. **Documented**: Updated in README and docs

## Automation Script

```bash
#!/bin/bash
# Automated MP4 generation script

# Start services
./scripts/start_demo.sh

# Wait for readiness
sleep 60

# Record demo
asciinema rec demos/phase1-faucet.cast \
  --title "SuperNet Phase 1 Demo" \
  --command "./demos/interactive_demo.sh"

# Convert to MP4
agg demos/phase1-faucet.cast demos/phase1-faucet.mp4

# Cleanup
./scripts/stop_demo.sh

echo "Demo MP4 created: demos/phase1-faucet.mp4"
```

## Troubleshooting

### Common Issues

**Recording fails to start:**
- Check asciinema installation
- Verify terminal compatibility
- Ensure sufficient disk space

**Conversion fails:**
- Install agg: `npm install -g @asciinema/agg`
- Check Node.js version compatibility
- Verify input file format

**Demo commands fail:**
- Ensure LocalNet is running
- Check service health
- Verify network connectivity

**Video quality issues:**
- Increase terminal font size
- Use high contrast color scheme
- Record at higher resolution
- Optimize compression settings

---

**Note**: The actual MP4 file should be generated using these instructions and committed to the repository to address the critical analysis findings.
