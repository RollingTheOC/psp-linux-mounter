#!/bin/bash

# PSP Auto Mounter Script
# This script automatically detects and mounts PSP with write permissions

# Configuration
MOUNT_POINT="/media/psp"
PSP_LABEL="PSP"
LOG_FILE="/tmp/psp_mount.log"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to log messages
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
    echo -e "$1"
}

# Function to check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_message "${YELLOW}Warning: Running as root. This is not recommended for regular use.${NC}"
    fi
}

# Function to create mount point if it doesn't exist
create_mount_point() {
    if [ ! -d "$MOUNT_POINT" ]; then
        log_message "${YELLOW}Creating mount point: $MOUNT_POINT${NC}"
        sudo mkdir -p "$MOUNT_POINT"
        if [ $? -eq 0 ]; then
            log_message "${GREEN}Mount point created successfully${NC}"
        else
            log_message "${RED}Failed to create mount point${NC}"
            exit 1
        fi
    fi
}

# Function to detect PSP device
detect_psp() {
    log_message "${YELLOW}Detecting PSP device...${NC}"
    
    # Method 1: Look for device by label
    PSP_DEVICE=$(blkid -L "$PSP_LABEL" 2>/dev/null)
    
    if [ -n "$PSP_DEVICE" ]; then
        log_message "${GREEN}Found PSP by label: $PSP_DEVICE${NC}"
        return 0
    fi
    
    # Method 2: Look for recently connected USB mass storage devices
    for device in /dev/sd*1; do
        if [ -b "$device" ]; then
            # Check if it's a removable device
            base_device=$(echo "$device" | sed 's/[0-9]*$//')
            if [ -f "/sys/block/$(basename $base_device)/removable" ]; then
                removable=$(cat "/sys/block/$(basename $base_device)/removable")
                if [ "$removable" = "1" ]; then
                    # Check filesystem type
                    fs_type=$(blkid -o value -s TYPE "$device" 2>/dev/null)
                    if [ "$fs_type" = "vfat" ] || [ "$fs_type" = "fat32" ]; then
                        PSP_DEVICE="$device"
                        log_message "${GREEN}Found potential PSP device: $PSP_DEVICE (filesystem: $fs_type)${NC}"
                        return 0
                    fi
                fi
            fi
        fi
    done
    
    # Method 3: Interactive selection if multiple devices found
    echo -e "${YELLOW}Available removable devices:${NC}"
    devices=()
    for device in /dev/sd*1; do
        if [ -b "$device" ]; then
            base_device=$(echo "$device" | sed 's/[0-9]*$//')
            if [ -f "/sys/block/$(basename $base_device)/removable" ]; then
                removable=$(cat "/sys/block/$(basename $base_device)/removable")
                if [ "$removable" = "1" ]; then
                    fs_type=$(blkid -o value -s TYPE "$device" 2>/dev/null)
                    size=$(lsblk -no SIZE "$device" 2>/dev/null)
                    echo "  $device - Size: $size, Filesystem: ${fs_type:-unknown}"
                    devices+=("$device")
                fi
            fi
        fi
    done
    
    if [ ${#devices[@]} -eq 0 ]; then
        log_message "${RED}No removable devices found. Make sure your PSP is connected in USB mode.${NC}"
        return 1
    elif [ ${#devices[@]} -eq 1 ]; then
        PSP_DEVICE="${devices[0]}"
        log_message "${GREEN}Auto-selected device: $PSP_DEVICE${NC}"
        return 0
    else
        echo -e "${YELLOW}Multiple devices found. Please select your PSP:${NC}"
        select device in "${devices[@]}"; do
            if [ -n "$device" ]; then
                PSP_DEVICE="$device"
                log_message "${GREEN}Selected device: $PSP_DEVICE${NC}"
                return 0
            fi
        done
    fi
    
    return 1
}

# Function to check if PSP is already mounted
check_if_mounted() {
    if mountpoint -q "$MOUNT_POINT"; then
        mounted_device=$(df "$MOUNT_POINT" | tail -1 | awk '{print $1}')
        log_message "${YELLOW}PSP is already mounted at $MOUNT_POINT (device: $mounted_device)${NC}"
        return 0
    fi
    return 1
}

# Function to mount PSP
mount_psp() {
    log_message "${YELLOW}Mounting PSP from $PSP_DEVICE to $MOUNT_POINT${NC}"
    
    # Mount with appropriate options for write access
    sudo mount -t vfat "$PSP_DEVICE" "$MOUNT_POINT" \
        -o uid=$(id -u),gid=$(id -g),fmask=113,dmask=002,rw,sync
    
    if [ $? -eq 0 ]; then
        log_message "${GREEN}PSP mounted successfully at $MOUNT_POINT${NC}"
        log_message "${GREEN}You now have read/write access to your PSP${NC}"
        
        # Display mount information
        echo -e "\n${GREEN}Mount Information:${NC}"
        df -h "$MOUNT_POINT"
        echo -e "\n${GREEN}Contents:${NC}"
        ls -la "$MOUNT_POINT" | head -10
        
        return 0
    else
        log_message "${RED}Failed to mount PSP${NC}"
        return 1
    fi
}

# Function to unmount PSP
unmount_psp() {
    if mountpoint -q "$MOUNT_POINT"; then
        log_message "${YELLOW}Unmounting PSP...${NC}"
        sudo umount "$MOUNT_POINT"
        if [ $? -eq 0 ]; then
            log_message "${GREEN}PSP unmounted successfully${NC}"
        else
            log_message "${RED}Failed to unmount PSP${NC}"
            return 1
        fi
    else
        log_message "${YELLOW}PSP is not currently mounted${NC}"
    fi
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [mount|unmount|status|help]"
    echo ""
    echo "Commands:"
    echo "  mount    - Mount the PSP (default action)"
    echo "  unmount  - Unmount the PSP"
    echo "  status   - Show current mount status"
    echo "  help     - Show this help message"
    echo ""
    echo "The script will automatically detect your PSP and mount it with write permissions."
}

# Function to show status
show_status() {
    if mountpoint -q "$MOUNT_POINT"; then
        mounted_device=$(df "$MOUNT_POINT" | tail -1 | awk '{print $1}')
        echo -e "${GREEN}PSP Status: MOUNTED${NC}"
        echo "Device: $mounted_device"
        echo "Mount Point: $MOUNT_POINT"
        echo ""
        df -h "$MOUNT_POINT"
    else
        echo -e "${YELLOW}PSP Status: NOT MOUNTED${NC}"
    fi
}

# Main script logic
main() {
    log_message "${GREEN}=== PSP Auto Mounter Started ===${NC}"
    
    case "${1:-mount}" in
        "mount")
            check_root
            create_mount_point
            
            if check_if_mounted; then
                show_status
                exit 0
            fi
            
            if detect_psp; then
                mount_psp
            else
                log_message "${RED}Could not detect PSP device${NC}"
                exit 1
            fi
            ;;
        "unmount")
            unmount_psp
            ;;
        "status")
            show_status
            ;;
        "help"|"-h"|"--help")
            show_usage
            ;;
        *)
            echo -e "${RED}Unknown command: $1${NC}"
            show_usage
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"