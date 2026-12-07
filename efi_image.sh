#!/usr/bin/env bash
# efi_image.sh - generate efi.bin and dtb.bin from a compiled kernel tree.
#
# Usage (called by sheepdog-slave.py --board-config):
#   bash efi_image.sh --kernel <path/to/Image> --dtb <path/to/board.dtb> \
#       [--ramdisk <ramdisk.gz>] [--output <dir>]
#
# --ramdisk / --output default to <script dir>/ramdisk.gz and <script dir>/images.
# Pass per-board values so several boards can build in parallel.
# The systemd-boot stubs are always read from <script dir>/efi_dir.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

KERNEL=""
DTB=""
ROOTFS_LABLE=""
RAMDISK="${SCRIPT_DIR}/ramdisk.gz"
OUTPUT="${SCRIPT_DIR}/images"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --kernel)       KERNEL="$2";       shift 2 ;;
        --dtb)          DTB="$2";          shift 2 ;;
        --rootfs-lable) ROOTFS_LABLE="$2"; shift 2 ;;
        --ramdisk)      RAMDISK="$2";      shift 2 ;;
        --output)       OUTPUT="$2";       shift 2 ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
done

if [[ -z "$KERNEL" || -z "$DTB" ]]; then
    echo "Usage: $0 --kernel <Image> --dtb <board.dtb> [--rootfs-lable <label>] [--ramdisk <ramdisk.gz>] [--output <dir>]" >&2
    exit 1
fi

ROOT_PART=""
if [[ -n "$ROOTFS_LABLE" ]]; then
    ROOT_PART="root=PARTLABEL=${ROOTFS_LABLE} "
fi
CMDLINE="console=ttyMSM0,115200n8 ${ROOT_PART}   earlycon softlockup_panic=1 nmi_watchdog=1 cpuidle.off=1 qcom_geni_serial.con_enabled=1 qcom_scm.download_mode=1 mitigations=auto reboot=panic_warm nokaslr drm.debug=0x102 log_buf_len=64M"

SYSTEMD_BOOT="${SCRIPT_DIR}/efi_dir/systemd-bootaa64.efi"
STUB="${SCRIPT_DIR}/efi_dir/linuxaa64.efi.stub"

#  \
#trace_event=qcom_scm:scm_smc_request,qcom_scm:scm_waitq_sleep,qcom_scm:scm_waitq_resume,qcom_scm:scm_waitq_get_wq_ctx,qcom_scm:scm_smc_done"
#trace_event=qcom_scm:scm_smc_request,qcom_scm:scm_waitq_sleep,qcom_scm:scm_waitq_resume,qcom_scm:scm_waitq_get_wq_ctx,qcom_scm:scm_smc_done
#CMDLINE="console=ttyMSM0,115200n8 earlycon qcom_geni_serial.con_enabled=1 qcom_scm.download_mode=1 mitigations=auto reboot=panic_warm nokaslr nosmp " #ignore_loglevel loglevel=8 initcall_debug"

mkdir -p "${OUTPUT}"

echo "==> Generating efi.bin"
generate_boot_bins.sh efi \
    --ramdisk      "${RAMDISK}" \
    --systemd-boot "${SYSTEMD_BOOT}" \
    --stub         "${STUB}" \
    --linux        "${KERNEL}" \
    --cmdline      "${CMDLINE}" \
    --output       "${OUTPUT}"

echo "==> Generating dtb.bin"
generate_boot_bins.sh dtb \
    --input  "${DTB}" \
    --output "${OUTPUT}"

echo "==> Done. Artifacts in ${OUTPUT}"
