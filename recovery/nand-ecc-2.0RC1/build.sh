#!/bin/bash
# Build orion_nand_ecc.ko against the Alt-F kernel tree (run inside the build chroot).
#   build.sh <kernel tree>
set -e
K=${1:?kernel tree}
D=$(cd "$(dirname "$0")" && pwd)
H=$K/drivers/mtd/nand/ecc-sw-hamming.c
# the calculate and correct functions of the kernel's soft Hamming ECC,
# static and renamed (the header's declarations are not included)
c_end=$(grep -n '^EXPORT_SYMBOL(ecc_sw_hamming_calculate);' $H | cut -d: -f1)
r_beg=$(grep -n '^int ecc_sw_hamming_correct(' $H | cut -d: -f1)
r_end=$(grep -n '^EXPORT_SYMBOL(ecc_sw_hamming_correct);' $H | cut -d: -f1)
{
	sed -n "1,$((c_end-1))p" $H
	sed -n "${r_beg},$((r_end-1))p" $H
} | sed -e '/#include <linux\/mtd\/nand-ecc-sw-hamming.h>/d' \
	-e 's/^int ecc_sw_hamming_calculate(/static int altf_hamming_calculate(/' \
	-e 's/^int ecc_sw_hamming_correct(/static int altf_hamming_correct(/' > $D/hamming.c
make -C $K ARCH=arm CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-} M=$D modules
