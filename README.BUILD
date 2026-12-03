# Building Alt-F

## Host

The build uses buildroot 2019.02.8, whose host tools don't compile with
current compilers (gcc 14). Build inside a Debian 10 "buster" system, for
example a chroot on a current Debian or a WSL2 Debian on Windows:

```sh
debootstrap buster /srv/buster http://archive.debian.org/debian
mount --bind /proc /srv/buster/proc; mount --bind /sys /srv/buster/sys
mount --rbind /dev /srv/buster/dev
chroot /srv/buster
```

Install the usual build tools in it (build-essential, bison, flex, gawk,
texinfo, gettext, python, unzip, bc, cpio, rsync, wget, git, squashfs-tools,
mtd-utils, u-boot-tools) and build as a normal user, not root.
`mkinitramfs.sh` uses sudo, so give that user sudo rights.

## Source

```sh
git clone <this repository> alt-f
cd alt-f
```

Git keeps the executable bits and the symlinks; copying the tree through a
Windows filesystem loses them.

## Build

```sh
rm -f .config
. exports dns325          # 'exports' must be sourced, not executed
./mktc.sh                 # once: the cross toolchain (gcc 7.4, uClibc-ng 1.0.44)
make > build.log 2>&1     # packages, kernel and root filesystem
./mkinitramfs.sh          # base and extra root filesystem images
./mkfw.sh                 # the firmware files
```

`dns325` builds the firmware for all the supported boxes: DNS-320 rev A
and B, DNS-320L, DNS-325 and DNR-322L.

> **Don't run two builds at the same time.** A kernel and a full build in
> parallel can run out of memory.

When finished, `build/binaries/dns325/` holds:

| File                        | Contents                              |
|-----------------------------|---------------------------------------|
| `Alt-F-<version>-<box>.bin` | the firmware files to flash, with `.sha1` files |
| `zImage`, `*.dtb`           | the kernel and device trees           |
| `rootfs.arm.*`              | the root filesystem images            |

The kernel is built from `build/project_build_arm/dns325/linux-6.12.120`,
configured from `local/dns325/linux-6.12.120.config`. After changing that
file in an existing build tree, also change the tree's `.config` (or delete
it), then run `make linux26`.

## Testing

There is no emulator for the boxes' Kirkwood chip, so the firmware is
tested on QEMU's ARM `versatilepb` board, with a kernel built from the
same 6.12 tree and config plus that board's drivers:

```sh
scripts/qemu-boot-test.sh image|start|stop|cmd "..."
scripts/qemu-svc-test.sh [web pages services ...]
```

`qemu-boot-test.sh` boots the real root filesystem images (and an emulated
settings flash). `qemu-svc-test.sh` tests the web interface, every page,
ssh/sftp, Samba, ftp over TLS and rsync from the host. Both are run as
root on the build host; see the top of each script.

`scripts/webtest-wsl.sh` runs only the web interface under qemu-user, which
is quicker for web page work.

Results of the last full test: [docs/TEST-REPORT.md](docs/TEST-REPORT.md).
