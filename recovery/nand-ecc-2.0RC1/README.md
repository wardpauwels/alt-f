# Recovering a box flashed with Alt-F 2.0RC1

The 2.0RC1 kernel lacks `CONFIG_MTD_NAND_ECC_SW_HAMMING`, so on a DNS-320,
DNS-320L, DNS-325 or DNR-322L the NAND driver fails at boot:

    orion_nand f4000000.nand: probe with driver orion_nand failed with error -524

The box still starts (from its base image), but without flash partitions:
no saved settings (address from DHCP), the Marvell placeholder MAC
(00:50:43:…), no extra image, and the Firmware page can't flash.

`orion_nand_ecc.ko` is the kernel's `orion_nand` driver with the kernel's
software Hamming ECC compiled in. It is built for exactly the 2.0RC1 kernel
(6.12.120). Loading it gives the box its flash partitions back, and then the
Firmware page can flash 2.0RC2.

## Steps

1. Copy the module to the box (from the PC):

       scp -O orion_nand_ecc.ko root@<box IP>:/tmp/

2. On the box (ssh), load it and check that the flash reads correctly:

       insmod /tmp/orion_nand_ecc.ko
       cat /proc/mtd
       nanddump -q /dev/mtd1 > /dev/null; nanddump -q /dev/mtd2 > /dev/null
       grep . /sys/class/mtd/mtd[0-6]/ecc_failures

   `/proc/mtd` must list mtd0 to mtd5 and every `ecc_failures` must be 0.
   Don't continue otherwise.

3. In the web interface, System → Firmware: flash the 2.0RC2 `.bin` and
   `.sha1` with FlashIt, then reboot.

## Building

    ./build.sh <path to the 2.0RC1 kernel tree>

`build.sh` copies the Hamming ECC functions out of the kernel tree's
`drivers/mtd/nand/ecc-sw-hamming.c` into `hamming.c` and builds the module.

## If the Firmware page runs out of memory

With no settings loaded (2.0RC1 can't read them) the box runs without swap,
and uploading the 73 MB .bin in the web page can fill its 128 MB of RAM
("Killed", the box stops answering; nothing is written). `flash-rc2.sh`
flashes over SSH instead and streams the extra image, so it never has to
fit in memory. Split the .bin with `dns323-fw -s` into `kernel`,
`initramfs` and `sqimage` (named `kernel-2.0RC2`, `initramfs-2.0RC2`,
`sqimage-2.0RC2`), list them in `SHA1SUMS` with `orion_nand_ecc.ko`, then:

    scp -O orion_nand_ecc.ko kernel-2.0RC2 initramfs-2.0RC2 SHA1SUMS flash-rc2.sh root@<box IP>:/tmp/
    cmd /c "ssh root@<box IP> sh /tmp/flash-rc2.sh < sqimage-2.0RC2"

(`cmd /c` because Windows PowerShell 5.1 corrupts binary data in a pipe.)
The script checks the files and partitions, writes the extra image first
and test-mounts it, then the base image and the kernel, each read back and
compared. Reboot only after it prints "ALL DONE".
Tested on a DNS-320 rev A1 on 2026-12-03.

## Flashing only the kernel and base image

For a box that already runs 2.0RC2 or later (the flash works), and a release
that only changes the kernel or the base image, `flash-kernel-initrd.sh`
writes just mtd1 and mtd2 and leaves the extra image, which is in use, alone.
It is also a way around a Firmware page that stops with "Some processes are
still running" (fixed in 2.0RC4). With `kernel-<version>` and
`initramfs-<version>` from `dns323-fw -s`, listed in `SHA1SUMS`:

    scp -O kernel-2.0RC3 initramfs-2.0RC3 SHA1SUMS flash-kernel-initrd.sh root@<box IP>:/tmp/
    ssh root@<box IP> sh /tmp/flash-kernel-initrd.sh 2.0RC3

Both partitions are read back and compared; reboot only after "ALL DONE".
Tested on a DNS-320 rev A1 on 2026-12-03 (2.0RC2 to 2.0RC3).
