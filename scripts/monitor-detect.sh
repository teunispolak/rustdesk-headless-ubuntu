#!/usr/bin/env bash
# /usr/local/bin/monitor-detect.sh

DUMMY_CONF_DIR="/etc/X11/xorg.conf.d"
DUMMY_CONF="$DUMMY_CONF_DIR/10-dummy.conf"
DUMMY_CONF_DISABLED="$DUMMY_CONF_DIR/10-dummy.conf.disabled"
LOCK_FILE="/var/run/monitor-detect.lock"

# Prevent concurrent executions
exec 200>"$LOCK_FILE"
flock -n 200 || exit 0

log() {
  logger -t monitor-detect "$@"
  echo "$@"
}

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

restart_gdm() {
  log "Restarting GDM to apply configuration changes"
  systemctl restart gdm3.service
}

# Check if this is boot-time detection (needs retry loop)
BOOT_MODE=false
if [ "$1" = "--boot" ]; then
  BOOT_MODE=true
fi

# Boot mode: retry loop to wait for hardware
if [ "$BOOT_MODE" = true ]; then
  log "Boot-time detection with retry loop"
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
  # Hot-plug mode: single check (hardware is already ready)
  monitor_connected
fi

config_changed=false

if monitor_connected; then
  if [ -f "$DUMMY_CONF" ]; then
    log "Monitor detected: disabling dummy config"
    mv "$DUMMY_CONF" "$DUMMY_CONF_DISABLED"
    config_changed=true
  fi
else
  if [ -f "$DUMMY_CONF_DISABLED" ]; then
    log "No monitor: enabling dummy config"
    mv "$DUMMY_CONF_DISABLED" "$DUMMY_CONF"
    config_changed=true
  fi
fi

# Only restart GDM if config actually changed
if [ "$config_changed" = true ]; then
  restart_gdm
fi

exit 0
