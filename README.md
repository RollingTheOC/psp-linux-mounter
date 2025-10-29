# PSP Linux Auto Mounter

This script automatically detects and mounts your PSP (PlayStation Portable) with write permissions on Linux systems.

## Features

- **Automatic Detection**: Detects PSP by label or as a removable USB device
- **Write Permissions**: Mounts with proper permissions for read/write access
- **Safety Checks**: Verifies if already mounted to prevent conflicts
- **Interactive Selection**: If multiple devices are found, allows you to choose
- **Logging**: Creates logs in `/tmp/psp_mount.log` for troubleshooting
- **Multiple Commands**: Support for mount, unmount, and status checking

## Prerequisites

- Linux system with `sudo` access
- PSP connected via USB in USB mode
- `blkid`, `lsblk`, and `mountpoint` utilities (usually pre-installed)

## Usage

### Basic Usage
```bash
# Mount PSP (default action)
./mount_psp.sh

# Or explicitly
./mount_psp.sh mount
```

### Other Commands
```bash
# Unmount PSP
./mount_psp.sh unmount

# Check mount status
./mount_psp.sh status

# Show help
./mount_psp.sh help
```

### Global Installation (Optional)
To use the script from anywhere:
```bash
sudo cp mount_psp.sh /usr/local/bin/mount_psp
```

Then you can run it from anywhere:
```bash
mount_psp
mount_psp unmount
mount_psp status
```

## How It Works

1. **Detection Methods**:
   - First tries to find device by label "PSP"
   - Then scans for removable USB devices with FAT filesystem
   - If multiple devices found, presents interactive selection

2. **Mount Configuration**:
   - Mount point: `/media/psp`
   - Filesystem: vfat (FAT32)
   - Options: `uid=$(id -u),gid=$(id -g),fmask=113,dmask=002,rw,sync`
   - This ensures you have full read/write access to files

3. **File Permissions**:
   - Files: readable/writable by user, readable by group
   - Directories: full access for user and group

## Troubleshooting

### PSP Not Detected
1. Make sure PSP is connected via USB
2. Set PSP to USB mode (Settings → USB Connection)
3. Check if device appears: `lsblk` or `dmesg | tail`

### Permission Issues
- Script requires `sudo` for mounting
- Make sure you're in the appropriate groups (usually `disk` or `storage`)

### Mount Fails
- Check if mount point exists and is accessible
- Verify filesystem is not corrupted
- Check logs in `/tmp/psp_mount.log`

### Device Already Mounted
The script will detect if PSP is already mounted and show current status.

## Configuration

You can modify these variables at the top of the script:
- `MOUNT_POINT`: Where to mount PSP (default: `/media/psp`)
- `PSP_LABEL`: Expected device label (default: "PSP")
- `LOG_FILE`: Log file location (default: `/tmp/psp_mount.log`)

## Safety Features

- Checks if already mounted to prevent conflicts
- Creates mount point if it doesn't exist
- Validates device before mounting
- Provides detailed logging for troubleshooting
- Uses safe mount options with sync to prevent data loss

## File Structure After Mounting

Once mounted, you'll typically see PSP directories like:
- `PSP/GAME/` - Homebrew games and applications
- `PSP/SAVEDATA/` - Game save files
- `MUSIC/` - Music files
- `VIDEO/` - Video files
- `PICTURE/` - Images and photos

You can now freely copy files to and from your PSP using any file manager or command line tools.