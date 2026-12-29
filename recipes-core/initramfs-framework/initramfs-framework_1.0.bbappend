FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# NOTE: 0002-only-scan-for-block-devices.patch is branch-specific: this copy
# targets wrynose oe-core (before d3a196f574). Do not sync it with master.
SRC_URI += "\
    file://plymouth \
    file://kmod \
    file://0002-only-scan-for-block-devices.patch \
    file://0003-notify-newroot-for-plymouth.patch \
"

PACKAGES:append = " \
    initramfs-module-plymouth \
    initramfs-module-kmod \
"

SUMMARY:initramfs-module-plymouth = "initramfs support for plymouth"
RDEPENDS:initramfs-module-plymouth = "${PN}-base plymouth ${@bb.utils.contains('DISTRO_FEATURES', 'systemd', 'systemd-udev-rules', '', d)}"
FILES:initramfs-module-plymouth = "/init.d/02-plymouth"

# Kernel modules to be loaded from the initramfs, e.g. to bring up the splash
# screen. The per-machine lists live in meta-torizon-bsp; order is significant
# there, since modules are probed in the order they are added to this variable.
INITRAMFS_EXTRA_KMODS ?= ""

def get_initramfs_kmods(d):
    kmods = d.getVar("INITRAMFS_EXTRA_KMODS").split()
    build_modules = [f"kernel-module-{m.replace('_', '-')}" for m in kmods]
    return " ".join(build_modules)

SUMMARY:initramfs-module-kmod = "initramfs support for loading kernel modules"
FILES:initramfs-module-kmod = "\
    /init.d/01-kmod \
    /etc/modules-load.d/* \
"
RDEPENDS:initramfs-module-kmod = "${@get_initramfs_kmods(d)} ${PN}-base"

do_install:append() {
    install -m 0755 ${UNPACKDIR}/plymouth ${D}/init.d/02-plymouth
    install -m 0755 ${UNPACKDIR}/kmod ${D}/init.d/01-kmod
}

do_install:append() {
    if [ -n "${INITRAMFS_EXTRA_KMODS}" ]; then
        install -d ${D}${sysconfdir}/modules-load.d/
        install -m 0755 /dev/null ${D}${sysconfdir}/modules-load.d/50-graphics.conf
        for i in ${INITRAMFS_EXTRA_KMODS}; do
            echo "${i}" >> ${D}${sysconfdir}/modules-load.d/50-graphics.conf
        done
    fi
}

# Required to ensure runtime SPDX data is updated when kernel modules change
do_create_runtime_spdx[rdeptask] = "virtual/kernel:do_create_runtime_spdx"
