. "$(dirname "$0")"/activate.sh || exit 1
echo "Flashing boot"
pmbootstrap flasher --method=fastboot flash_kernel
pmbootstrap flasher --method=fastboot flash_rootfs
