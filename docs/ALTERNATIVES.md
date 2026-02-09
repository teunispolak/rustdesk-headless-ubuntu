# Alternatives Investigated

This document describes approaches considered and tested for headless Rustdesk access on Ubuntu.

## Approach 1: Wayland with Local Monitor

### Configuration

- `WaylandEnable=true` in `/etc/gdm3/custom.conf`
- Default Ubuntu Desktop setup
- Physical monitor connected

### Operation

Rustdesk connection triggers a Portal dialog on the local monitor. User must confirm "Remote interaction" permission interactively.

### Use Case

Always have a monitor attached.

### Outcome

Not suitable for headless operation. Requires physical presence for each connection.

## Approach 2: X11 with Static Dummy Config

### Configuration

- `WaylandEnable=false` in `/etc/gdm3/custom.conf`
- `/etc/X11/xorg.conf.d/10-dummy.conf` present permanently
- No monitor detection

### Operation

X11 loads dummy configuration at boot. System operates headless without physical monitor.

### Use Case

Dedicated headless server with no local access needed.

### Drawback

Local monitor does not work when needed. Emergency access requires Live USB procedure.

### References

Solution based on [rustdesk/rustdesk#6950](https://github.com/rustdesk/rustdesk/discussions/6950).

## Approach 3: X11 with Boot-Time Monitor Detection

### Configuration

- `WaylandEnable=false` in `/etc/gdm3/custom.conf`
- Dynamic dummy configuration toggle
- Status file detection with retry loop
- Systemd service runs before GDM

### Operation

Script detects monitor presence during boot:
- Monitor connected: disable dummy config, use physical display
- No monitor: enable dummy config, provide virtual display

### Detection Method

Monitors DRM connector status files for `connected` state.

#### Status File Detection

```bash
monitor_connected() {
  for status_file in /sys/class/drm/card1-*/status; do
    [ -f "$status_file" ] || continue
    if grep -q "^connected$" "$status_file"; then
      return 0
    fi
  done
  return 1
}
```

#### Boot Retry Loop

```bash
MAX_TRIES=8
SLEEP_SECS=0.5

tries=0
while [ "$tries" -lt "$MAX_TRIES" ]; do
  if monitor_connected; then
    break
  fi
  tries=$((tries + 1))
  sleep "$SLEEP_SECS"
done
```

### Use Case

Headless operation with option to plug in monitor and reboot when local access needed.

### Improvement Over Approach 2

No emergency recovery needed. Simply connect monitor and reboot.

### Limitation

Requires reboot when connecting or disconnecting monitor.

## Approach 4: X11 with Hot-Plug Support

### Configuration

- All features from Approach 3
- Udev rules for runtime detection
- Hot-plug script execution without `--boot` flag

### Operation

System responds to monitor connect/disconnect events without reboot:
- Monitor connected while running: disable dummy config, restart GDM
- Monitor disconnected while running: enable dummy config, restart GDM

### Udev Rule

```
ACTION=="change", KERNEL=="card[0-9]-*", SUBSYSTEM=="drm", RUN+="/usr/local/bin/monitor-detect.sh"
```

### Detection Logic

```bash
if [ "$BOOT_MODE" = true ]; then
  # Boot: use retry loop
  MAX_TRIES=8
  SLEEP_SECS=0.5
  tries=0
  while [ "$tries" -lt "$MAX_TRIES" ]; do
    if monitor_connected; then
      break
    fi
    tries=$((tries + 1))
    sleep "$SLEEP_SECS"
  done
else
  # Hot-plug: single check
  monitor_connected
fi
```

### Configuration Change Detection

```bash
config_changed=false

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

if [ "$config_changed" = true ]; then
  restart_gdm
fi
```

### Use Case

Headless operation with ability to plug and unplug monitor on the fly.

### Final Solution

This approach was selected as the final implementation.

## Status vs EDID Detection

Two methods were evaluated for monitor detection.

### Status File Method (Chosen)

Checks `/sys/class/drm/card1-*/status` for `connected` state.

#### Characteristics

- First property available during boot
- Appears when DRM connector is created
- Independent of EDID read success
- Available even when EDID parsing fails

#### Implementation

```bash
monitor_connected() {
  for status_file in /sys/class/drm/card1-*/status; do
    [ -f "$status_file" ] || continue
    if grep -q "^connected$" "$status_file"; then
      return 0
    fi
  done
  return 1
}
```

### EDID Method (Investigated)

Reads `/sys/class/drm/card1-*/edid` for monitor identification data.

#### Characteristics

- Confirms actual monitor data present
- Appears later in boot sequence (after status)
- May be delayed or absent during hardware initialization
- More complex parsing required

#### Implementation

```bash
monitor_connected() {
  for edid_file in /sys/class/drm/card1-*/edid; do
    if [ -f "$edid_file" ]; then
      edid_chunk=$(dd if="$edid_file" bs=1 count=16 2>/dev/null | hexdump -v -e '16/1 "%02x"')
      if [ -n "$edid_chunk" ]; then
        return 0
      fi
    fi
  done
  return 1
}
```

### Boot Sequence Timeline

Based on DRM initialization:

1. DRM connector created
2. Status file appears (`connected`, `disconnected`, `unknown`)
3. Hardware probed
4. EDID read from monitor
5. Display modes calculated

### Decision Rationale

Status file method chosen for:
- Earlier availability during boot
- Simpler implementation
- Reliable detection without EDID dependency
- Sufficient for configuration toggle decision

EDID method provides additional data but unnecessary for this use case.

### References

Analysis based on [DRM/KMS documentation](https://wiki.st.com/stm32mpu/wiki/How_to_get_name_and_current_status_of_a_DRM_connector) and boot-time testing.

## Comparison Summary

| Approach | Headless | Local Monitor | Reboot Required | Hot-Plug | Emergency Recovery |
|----------|----------|---------------|-----------------|----------|-------------------|
| 1. Wayland + Local | No | Yes | No | N/A | Not needed |
| 2. Static Dummy | Yes | No | No | N/A | Live USB required |
| 3. Boot Detection | Yes | Yes | Yes | No | Not needed |
| 4. Hot-Plug (Final) | Yes | Yes | No | Yes | Not needed |

The final solution (Approach 4) provides full flexibility for both headless operation and local monitor access without manual intervention.
