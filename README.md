# Rustdesk Headless Ubuntu

Monitor detection and X11 configuration management for headless Rustdesk remote access on Ubuntu.

## Problem

Rustdesk and X11 require a display device to start the desktop environment. Without a physical monitor or HDMI dongle, remote access fails with `Remote error: no Display`.

## Solution

This system detects HDMI monitor presence at boot and during hot-plug events, then toggles an X11 dummy monitor configuration:

- Monitor connected: disable dummy config, use physical display
- No monitor: enable dummy config, provide virtual display for headless operation

The solution supports:
- Boot-time detection with retry loop (hardware initialization delay)
- Hot-plug detection via udev rules
- Minimal GDM restarts (only when configuration changes)
- Lock file to prevent concurrent executions

## Quick Start

See [INSTALLATION.md](docs/INSTALLATION.md) for complete setup instructions.

Basic installation:
1. Copy `scripts/monitor-detect.sh` to `/usr/local/bin/`
2. Copy `systemd/monitor-detect-boot.service` to `/etc/systemd/system/`
3. Copy `config/10-dummy.conf` to `/etc/X11/xorg.conf.d/`
4. Enable X11 (set `WaylandEnable=false` in `/etc/gdm3/custom.conf`)
5. Enable the systemd service

## Requirements

- Ubuntu 24.04 LTS
- X11 (Wayland not supported by Rustdesk)
- Physical or virtual display device

## Documentation

- [INSTALLATION.md](docs/INSTALLATION.md) - Setup and configuration
- [SOLUTION.md](docs/SOLUTION.md) - Technical implementation details
- [ALTERNATIVES.md](docs/ALTERNATIVES.md) - Approaches considered and tested
- [EMERGENCY_RECOVERY.md](docs/EMERGENCY_RECOVERY.md) - Recovery procedures

## Approach Evolution

This solution evolved through four approaches:

1. **Wayland with local monitor** - requires interactive confirmation
2. **Static dummy config** - works headless but blocks local monitor use
3. **Boot-time detection** - dynamic configuration based on monitor presence
4. **Hot-plug support** - adds runtime detection for monitor connect/disconnect

See [ALTERNATIVES.md](docs/ALTERNATIVES.md) for detailed comparison.

## License

MIT License - see LICENSE file for details.

## Credits

Dummy configuration approach based on discussion in [rustdesk/rustdesk#6950](https://github.com/rustdesk/rustdesk/discussions/6950).
