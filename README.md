# Headless Ubuntu setup for RustDesk

## Goal

Enable RustDesk to access a headless Ubuntu server.

## Key issues

**RustDesk and X11** - Wayland has become the default display driver in Ubuntu. RustDesk version 1.4.4 however needs a X11 session on the Ubuntu server to connect to.

**X11 and headless** - X11 needs a display device to start the desktop environment. Without a physical monitor or HDMI dongle, X11 fails and RustDesk throws a `Remote error: no Displays` message.

## Solution

Detect monitor presence. Depending on the outcome, use the physical monitor or a virtual monitor:

- Monitor connected:    disable dummy config file, use physical display
- No monitor connected:  enable dummy config file to provide virtual display for headless operation

Use the following mechanisms:
- Boot-time detection (with a retry loop to match hardware initialization delay)
- Hot-plug detection (via udev rules)
- GDM restarts (when plugging or unplugging a monitor)
- Lock file to prevent concurrent executions

## Quick start

Basic installation:
1. Copy `scripts/monitor-detect.sh` to `/usr/local/bin/`
2. Copy `systemd/monitor-detect-boot.service` to `/etc/systemd/system/`
3. Copy `config/10-dummy.conf` to `/etc/X11/xorg.conf.d/`
4. Enable X11 (set `WaylandEnable=false` in `/etc/gdm3/custom.conf`)
5. Enable the systemd service

See [INSTALLATION.md](docs/INSTALLATION.md) for complete setup instructions.

## Main components

- Ubuntu 24.04 LTS
- RustDesk v 1.4.4
- Physical or virtual display device

## Documentation

- [INSTALLATION.md](docs/INSTALLATION.md) - Setup and configuration
- [SOLUTION.md](docs/SOLUTION.md) - Technical implementation details
- [ALTERNATIVES.md](docs/ALTERNATIVES.md) - Approaches considered and tested
- [EMERGENCY_RECOVERY.md](docs/EMERGENCY_RECOVERY.md) - Recovery procedures

## Approach evolution

The setup was created in the following increments:

1. **Dedicated X11 session under Wayland** - requires user confirmation on a physical monitor
2. **Dummy monitor** - headless; cumbersome to add a physical monitor if needed
3. **Boot-time monitor detection** - headless; attach physical monitor and reboot if needed
4. **Hot-plug support** - headless; connect/disconnect a physical monitor on the fly

See [ALTERNATIVES.md](docs/ALTERNATIVES.md) for details.

## License

MIT License - see LICENSE file for details.

## Credits

Dummy monitor approach based on discussion in [rustdesk/rustdesk#6950](https://github.com/rustdesk/rustdesk/discussions/6950).

Toggling the dummy monitor configuration file depending on physical monitor presence: [StackExchange](https://superuser.com/questions/1774401/how-to-create-a-hotpluggable-dummy-monitor-in-x11)
