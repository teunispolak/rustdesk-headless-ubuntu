# Technical solution

## X11 dummy monitor

X11 requires a display device to initialize the desktop environment. Without a physical monitor, the X server fails to start.

A dummy monitor configuration provides a virtual display device that satisfies X11 requirements. The configuration defines:

- Virtual device driver (`dummy`)
- Video memory allocation (256MB)
- Monitor specifications (sync ranges)
- Screen resolution (1920x1080)

The dummy configuration file is located at `/etc/X11/xorg.conf.d/10-dummy.conf`.

## Monitor detection method

The solution detects physical monitors using DRM (Direct Rendering Manager) connector status files.

### Status file location

```
/sys/class/drm/card1-*/status
```

Each connector (HDMI, DisplayPort, DVI) has a status file containing one of three values:
- `connected` - monitor detected
- `disconnected` - no monitor
- `unknown` - state uncertain

### Why status file

The connector status file is the first property to appear during boot. EDID data and mode information become available later in the initialization sequence.

Status file timeline:
1. DRM connector created
2. Status file appears (immediate)
3. Hardware probed
4. EDID read (if monitor present)
5. Modes calculated (requires EDID)

This makes status the most reliable early boot indicator.

### Why card1

Most systems expose multiple DRM devices:
- `card0` - typically the primary GPU
- `card1` - often the GPU driving external connectors

The script targets `card1-*` to detect external HDMI connections. Adjust if your system differs.

Verify your card assignments:
```bash
ls -l /sys/class/drm/
```

## Detection modes

### Boot mode

Executed via systemd service with `--boot` flag.

Hardware initialization during boot takes time. The script implements a retry loop:
- Maximum tries: 8
- Sleep interval: 0.5 seconds
- Total wait: up to 4 seconds

This accommodates delayed hardware detection.

### Hot-plug mode

Triggered by udev rules when monitors are connected or disconnected.

No retry loop needed. Hardware is already initialized. Single status check suffices.

## Configuration toggle logic

```bash
if monitor_connected; then
  if [ -f "$DUMMY_CONF" ]; then
    mv "$DUMMY_CONF" "$DUMMY_CONF_DISABLED"
    config_changed=true
  fi
else
  if [ -f "$DUMMY_CONF_DISABLED" ]; then
    mv "$DUMMY_CONF_DISABLED" "$DUMMY_CONF"
    config_changed=true
  fi
fi
```

The script renames the configuration file instead of modifying contents:
- `10-dummy.conf` - active (X11 loads this)
- `10-dummy.conf.disabled` - inactive (X11 ignores this)

GDM restarts only when configuration changes.

## Lock file mechanism

```bash
LOCK_FILE="/var/run/monitor-detect.lock"
exec 200>"$LOCK_FILE"
flock -n 200 || exit 0
```

The lock prevents concurrent executions. Critical during hot-plug events where multiple udev triggers may occur.

## Systemd service timing

```
[Unit]
Before=display-manager.service
After=systemd-udev-settle.service
DefaultDependencies=no
```

Service ordering:
1. `systemd-udev-settle.service` - wait for device initialization
2. `monitor-detect-boot.service` - configure display
3. `display-manager.service` (GDM) - start GUI

This ensures correct configuration before GDM starts.

`DefaultDependencies=no` prevents circular dependencies during early boot.

## GDM restart strategy

The script restarts GDM only when configuration changes:

```bash
if [ "$config_changed" = true ]; then
  restart_gdm
fi
```

This minimizes disruption. No restart occurs if:
- Monitor state unchanged
- Configuration already matches current state

## Status detection implementation

```bash
monitor_connected() {
  for status_file in /sys/class/drm/card1-*/status; do
    [ -f "$status_file" ] || continue
    if grep -q "^connected$" "$status_file"; then
      log "Monitor detected on $status_file"
      return 0
    fi
  done
  return 1
}
```

The function:
- Iterates all card1 connectors
- Checks for exact match of `connected`
- Returns success on first match
- Returns failure if no connectors show `connected`

Exact match prevents false positives from `disconnected` substring.

## Logging

All operations log to:
- System journal: `journalctl -t monitor-detect`
- Console output during script execution

Log messages include:
- Monitor detection events
- Configuration changes
- GDM restart triggers

## Integration points

The solution integrates with:
- DRM/KMS subsystem (monitor detection)
- X11 configuration system (dummy monitor)
- Systemd (boot-time execution, service dependencies)
- Udev (hot-plug events)
- GDM (display manager restart)

Each component serves a specific function in the detection and configuration pipeline.
