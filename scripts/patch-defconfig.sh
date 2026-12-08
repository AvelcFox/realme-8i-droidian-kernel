#!/usr/bin/env bash
set -euo pipefail

KERNEL_DIR="${1:-kernel}"
DEFCONFIG="${2:-arch/arm64/configs/spaced_defconfig}"

cd "$KERNEL_DIR"

# Remove dangling KernelSU references if submodule isn't checked out (not needed for Droidian)
if [ ! -f drivers/kernelsu/Kconfig ]; then
    sed -i '/kernelsu/d' drivers/Kconfig drivers/Makefile || true
fi

echo "=== Applying Halium / Droidian kernel config flags to $DEFCONFIG ==="

set_opt() {
    local key="$1"
    local val="$2"
    sed -i "/^${key}=/d; /^# ${key} is not set/d" "$DEFCONFIG"
    if [[ "$val" == "n" ]]; then
        echo "# ${key} is not set" >> "$DEFCONFIG"
    else
        echo "${key}=${val}" >> "$DEFCONFIG"
    fi
}

# Disable Android-only restrictions that break Linux userspace
set_opt CONFIG_ANDROID_PARANOID_NETWORK n
set_opt CONFIG_SECURITY_SELINUX_DISABLE y

# Core Halium / systemd / LXC requirements
for opt in \
    CONFIG_SYSVIPC \
    CONFIG_POSIX_MQUEUE \
    CONFIG_FHANDLE \
    CONFIG_EXPORTFS \
    CONFIG_INOTIFY_USER \
    CONFIG_FANOTIFY \
    CONFIG_AUTOFS4_FS \
    CONFIG_TMPFS \
    CONFIG_TMPFS_POSIX_ACL \
    CONFIG_TMPFS_XATTR \
    CONFIG_DEVTMPFS \
    CONFIG_DEVTMPFS_MOUNT \
    CONFIG_UNIX98_PTYS \
    CONFIG_DEVPTS_MULTIPLE_INSTANCES \
    CONFIG_NAMESPACES \
    CONFIG_UTS_NS \
    CONFIG_IPC_NS \
    CONFIG_USER_NS \
    CONFIG_PID_NS \
    CONFIG_NET_NS \
    CONFIG_CGROUPS \
    CONFIG_CGROUP_FREEZER \
    CONFIG_CGROUP_PIDS \
    CONFIG_CGROUP_DEVICE \
    CONFIG_CGROUP_CPUACCT \
    CONFIG_CGROUP_SCHED \
    CONFIG_CGROUP_BPF \
    CONFIG_CPUSETS \
    CONFIG_MEMCG \
    CONFIG_MEMCG_SWAP \
    CONFIG_MEMCG_SWAP_ENABLED \
    CONFIG_BLK_CGROUP \
    CONFIG_NET_CLS_CGROUP \
    CONFIG_CGROUP_NET_PRIO \
    CONFIG_OVERLAY_FS \
    CONFIG_SQUASHFS \
    CONFIG_SQUASHFS_XZ \
    CONFIG_EXT4_FS \
    CONFIG_EXT4_FS_POSIX_ACL \
    CONFIG_EXT4_FS_SECURITY \
    CONFIG_FUSE_FS \
    CONFIG_VETH \
    CONFIG_BRIDGE \
    CONFIG_BRIDGE_NETFILTER \
    CONFIG_VLAN_8021Q \
    CONFIG_MACVLAN \
    CONFIG_IPVLAN \
    CONFIG_NETFILTER \
    CONFIG_NETFILTER_ADVANCED \
    CONFIG_NF_CONNTRACK \
    CONFIG_IP_NF_IPTABLES \
    CONFIG_IP_NF_FILTER \
    CONFIG_IP_NF_NAT \
    CONFIG_IP_NF_MANGLE \
    CONFIG_IP6_NF_IPTABLES \
    CONFIG_IP6_NF_FILTER \
    CONFIG_NETFILTER_XT_MATCH_ADDRTYPE \
    CONFIG_NETFILTER_XT_MATCH_COMMENT \
    CONFIG_NETFILTER_XT_MATCH_CONNMARK \
    CONFIG_NETFILTER_XT_MATCH_CONNTRACK \
    CONFIG_NETFILTER_XT_MATCH_MULTIPORT \
    CONFIG_NETFILTER_XT_TARGET_CHECKSUM \
    CONFIG_VT \
    CONFIG_VT_CONSOLE \
    CONFIG_SECCOMP \
    CONFIG_SECCOMP_FILTER \
    CONFIG_ANDROID_BINDER_IPC \
    CONFIG_ANDROID_BINDERFS \
    CONFIG_ASHMEM \
    CONFIG_USB_CONFIGFS \
    CONFIG_USB_CONFIGFS_RNDIS \
    CONFIG_USB_CONFIGFS_F_FS \
    CONFIG_USB_CONFIGFS_ACM \
    CONFIG_USB_CONFIGFS_MASS_STORAGE \
    CONFIG_USB_F_RNDIS \
    CONFIG_BLK_DEV_LOOP \
    CONFIG_BLK_DEV_DM \
    CONFIG_DM_CRYPT \
    CONFIG_DM_VERITY \
    CONFIG_CRYPTO_USER_API_HASH \
    CONFIG_CRYPTO_USER_API_SKCIPHER \
    CONFIG_KEYS \
    CONFIG_PERSISTENT_KEYRINGS \
    CONFIG_ENCRYPTED_KEYS \
    CONFIG_KEY_DH_OPERATIONS \
    CONFIG_SIGNALFD \
    CONFIG_TIMERFD \
    CONFIG_EPOLL \
    CONFIG_AIO \
    CONFIG_DMIID \
    CONFIG_PROC_CHILDREN \
    CONFIG_CHECKPOINT_RESTORE \
    CONFIG_KPROBES \
    CONFIG_BPF_SYSCALL \
    CONFIG_UINPUT \
    CONFIG_BT \
    CONFIG_BT_BREDR \
    CONFIG_BT_RFCOMM \
    CONFIG_BT_RFCOMM_TTY \
    CONFIG_BT_BNEP \
    CONFIG_BT_HIDP \
    CONFIG_BT_LE \
    CONFIG_BT_HCIVHCI \
    CONFIG_UHID \
    CONFIG_RFKILL
do
    set_opt "$opt" y
done

# Run official Halium check-kernel-config in auto-fix mode if available
if curl -fsSL "https://raw.githubusercontent.com/halium/halium-boot/halium-12.0/check-kernel-config" -o /tmp/check-kernel-config; then
    chmod +x /tmp/check-kernel-config
    echo "=== Running halium check-kernel-config -w ==="
    /tmp/check-kernel-config "$DEFCONFIG" -w || true
fi

echo "=== Defconfig patched successfully ==="
