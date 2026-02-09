# Installation

## Prerequisites

- Ubuntu 24.04 LTS Desktop
- Root or sudo access
- X11 display server (Wayland must be disabled)
- Rustdesk installed

## Switch from Wayland to X11

Edit `/etc/gdm3/custom.conf`:

```bash
sudo nano /etc/gdm3/custom.conf
```

Set:
```
WaylandEnable=false
```

Reboot to apply changes.

Verify X11 is active:
```bash
echo $XDG_SESSION_TYPE
```

Output should be `x11`.

## Install Monitor Detection

### 1. Install Script

```bash
sudo cp scripts/monitor-detect.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/monitor-detect.sh
```

### 2. Install Dummy Configuration

```bash
sudo mkdir -p /etc/X11/xorg.conf.d
sudo cp config/10-dummy.conf /etc/X11/xorg.conf.d/
```

### 3. Install Systemd Service

```bash
sudo cp systemd/monitor-detect-boot.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable monitor-detect-boot.service
```

### 4. Optional: Install Udev Rules for Hot-Plug

Create `/etc/udev/rules.d/99-monitor-detect.rules`:

```
ACTION=="change", KERNEL=="card[0-9]-*", SUBSYSTEM=="drm", RUN+="/usr/local/bin/monitor-detect.sh"
```

Reload udev:
```bash
sudo udevadm control --reload-rules
```

## Testing

### Test Boot Detection

Reboot with monitor disconnected:
```bash
sudo reboot
```

Check service status:
```bash
sudo systemctl status monitor-detect-boot.service
```

Check logs:
```bash
journalctl -u monitor-detect-boot.service
```

Verify dummy config is active:
```bash
ls -l /etc/X11/xorg.conf.d/10-dummy.conf
```

### Test Hot-Plug

Connect or disconnect monitor while system is running.

Check logs:
```bash
journalctl -t monitor-detect -f
```

Verify configuration toggle:
```bash
ls -l /etc/X11/xorg.conf.d/10-dummy.conf*
```

## Troubleshooting

### Service Fails to Start

Check service status:
```bash
sudo systemctl status monitor-detect-boot.service
```

Check script permissions:
```bash
ls -l /usr/local/bin/monitor-detect.sh
```

### Dummy Config Not Toggling

Verify correct DRM card:
```bash
ls /sys/class/drm/
```

If using card0 instead of card1, edit script to change:
```bash
for status_file in /sys/class/drm/card0-*/status; do
```

### GDM Restart Not Working

Check GDM service name:
```bash
systemctl status gdm3.service
systemctl status gdm.service
```

Edit script if needed to match your system.

### Monitor Not Detected at Boot

Increase retry count in script. Edit `/usr/local/bin/monitor-detect.sh`:
```bash
MAX_TRIES=16  # increase from 8
```

### Hot-Plug Not Working

Verify udev rules are loaded:
```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

Test manual execution:
```bash
sudo /usr/local/bin/monitor-detect.sh
```

## Uninstallation

```bash
sudo systemctl disable monitor-detect-boot.service
sudo systemctl stop monitor-detect-boot.service
sudo rm /etc/systemd/system/monitor-detect-boot.service
sudo rm /usr/local/bin/monitor-detect.sh
sudo rm /etc/udev/rules.d/99-monitor-detect.rules
sudo rm /etc/X11/xorg.conf.d/10-dummy.conf*
sudo systemctl daemon-reload
sudo udevadm control --reload-rules
```

Restore Wayland if desired by editing `/etc/gdm3/custom.conf`.
