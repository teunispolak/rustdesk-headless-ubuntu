# Emergency Recovery

This procedure recovers access when network configuration is broken or the system cannot be reached remotely.

## When Recovery Is Needed

- Network configuration disabled or corrupted
- Cannot connect via Rustdesk
- System running with static dummy config (Approach 2)
- Need local GUI access for troubleshooting

## Prerequisites

- Ubuntu 24.04 LTS Live USB stick
- Physical access to the machine
- Monitor, keyboard, and mouse

## Recovery Procedure

### 1. Create Live USB

Create Ubuntu 24.04 installation media using balenaEtcher or similar tool.

Reference: [Ubuntu USB creation guide](https://documentation.ubuntu.com/desktop/en/latest/how-to/create-a-bootable-usb-stick/)

### 2. Connect Hardware

- Insert Live USB stick into front USB port
- Connect monitor to HDMI port
- Connect keyboard and mouse to rear USB ports

### 3. Boot from Live USB

- Power on system
- Press F2 immediately to enter BIOS setup
- Set UEFI USB as first boot device
- Exit BIOS (system reboots from USB stick)

### 4. Start Ubuntu Live Environment

- Select "Try or Install Ubuntu" (or wait for auto-selection)
- Live environment loads (uses Wayland by default)
- System SSD appears in left sidebar
- Network shows "ubuntu.local" (this is the Live USB, not your system)

### 5. Enable Wayland on System SSD

Mount the system SSD and edit GDM configuration.

```bash
# Mount system partition (adjust device name if needed)
sudo mount /dev/sda2 /mnt

# Edit GDM configuration
sudo nano /mnt/etc/gdm3/custom.conf
```

Set:
```
WaylandEnable=true
```

Save and exit.

Unmount:
```bash
sudo umount /mnt
```

### 6. Shutdown and Remove USB

- Click power button (top right)
- Select "Power Off"
- Remove USB stick when system powers down

### 7. Boot from System SSD

- Power on system
- System boots from SSD
- GDM login screen appears on monitor

### 8. Login with Wayland

- Select user account
- Click gear icon (bottom right of login screen)
- Select "Ubuntu" (not "Ubuntu on Xorg")
- Enter password and login

Desktop loads using Wayland.

### 9. Repair System

Fix network configuration or other issues.

Test network connectivity before proceeding.

Do not attempt Rustdesk connection while using Wayland. Rustdesk requires X11.

### 10. Restore X11 Configuration

After repairs are complete, restore X11 for Rustdesk.

Edit GDM configuration:
```bash
sudo nano /etc/gdm3/custom.conf
```

Set:
```
WaylandEnable=false
```

### 11. Return to Headless Operation

- Power off system
- Disconnect monitor, keyboard, and mouse
- Power on system
- System boots headless with X11
- Connect via Rustdesk

## Alternative: Disable Dummy Config via Live USB

If the system has a static dummy configuration (Approach 2) and you need local monitor access:

### Mount and Rename Dummy Config

```bash
# Mount system partition
sudo mount /dev/sda2 /mnt

# Disable dummy configuration
sudo mv /mnt/etc/X11/xorg.conf.d/10-dummy.conf \
       /mnt/etc/X11/xorg.conf.d/10-dummy.conf.disabled

# Unmount
sudo umount /mnt
```

Boot normally. System will use physical monitor instead of dummy configuration.

## BIOS Access

- Power on
- Press F2 during boot
- BIOS setup appears

Useful for:
- Changing boot order
- Enabling Wake-on-LAN
- Checking hardware configuration

## Recovery from Approach 2 to Approach 4

To upgrade from static dummy config to dynamic detection:

1. Follow recovery procedure above
2. Install monitor detection solution (see INSTALLATION.md)
3. Keep dummy config file in place (will be toggled by script)
4. Enable systemd service
5. Optional: add udev rules for hot-plug support

System will automatically manage dummy configuration based on monitor presence.

## Notes

- Live USB environment uses Wayland by default
- System SSD uses X11 when `WaylandEnable=false`
- "ubuntu.local" hostname indicates Live USB, not system installation
- Always verify network configuration before disconnecting monitor
- Test Rustdesk connection before leaving system headless

## Device Names

System SSD partition may vary:
- `/dev/sda2` - common on systems with single disk
- `/dev/nvme0n1p2` - NVMe drives
- Check `lsblk` to identify correct partition

Mount the root partition (typically partition 2 on Ubuntu installations).
