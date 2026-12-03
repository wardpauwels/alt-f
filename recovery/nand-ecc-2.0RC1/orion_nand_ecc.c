// SPDX-License-Identifier: GPL-2.0
/*
 * Recovery module for Alt-F 2.0RC1 on Kirkwood boxes (DNS-320/320L/325).
 *
 * The 2.0RC1 kernel was built without CONFIG_MTD_NAND_ECC_SW_HAMMING, so the
 * built-in orion_nand driver fails to probe (-ENOTSUPP) and the box has no
 * flash: no settings, no extra image, and the Firmware page cannot flash.
 *
 * This module is the orion_nand driver (drivers/mtd/nand/raw/orion_nand.c,
 * 6.12) with the software Hamming ECC of drivers/mtd/nand/ecc-sw-hamming.c
 * compiled in and used as an "on host" ECC engine: same 256-byte steps, same
 * 3 ECC bytes per step, same OOB layout (nand_get_large_page_hamming_ooblayout)
 * and same byte order as the soft Hamming ECC the flash was written with, so
 * reads and writes are identical to what a kernel with that option does.
 *
 * Loading it binds to the NAND controller the built-in driver left unbound
 * and registers the partitions from the device tree (mtd0..mtd6).
 */

#include <linux/slab.h>
#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/of.h>
#include <linux/mtd/mtd.h>
#include <linux/mtd/rawnand.h>
#include <linux/mtd/partitions.h>
#include <linux/clk.h>
#include <linux/err.h>
#include <linux/io.h>
#include <linux/sizes.h>
#include <linux/platform_data/mtd-orion_nand.h>

/* altf_hamming_calculate() and altf_hamming_correct(), made static */
#include "hamming.c"

struct orion_nand_info {
	struct nand_controller controller;
	struct nand_chip chip;
	struct clk *clk;
};

static void orion_nand_cmd_ctrl(struct nand_chip *nc, int cmd,
				unsigned int ctrl)
{
	struct orion_nand_data *board = nand_get_controller_data(nc);
	u32 offs;

	if (cmd == NAND_CMD_NONE)
		return;

	if (ctrl & NAND_CLE)
		offs = (1 << board->cle);
	else if (ctrl & NAND_ALE)
		offs = (1 << board->ale);
	else
		return;

	if (nc->options & NAND_BUSWIDTH_16)
		offs <<= 1;

	writeb(cmd, nc->legacy.IO_ADDR_W + offs);
}

static void orion_nand_read_buf(struct nand_chip *chip, uint8_t *buf, int len)
{
	void __iomem *io_base = chip->legacy.IO_ADDR_R;
	uint64_t *buf64;
	int i = 0;

	while (len && (unsigned long)buf & 7) {
		*buf++ = readb(io_base);
		len--;
	}
	buf64 = (uint64_t *)buf;
	while (i < len/8) {
		register uint64_t x asm ("r2");

		asm volatile ("ldrd\t%0, [%1]" : "=&r" (x) : "r" (io_base));
		buf64[i++] = x;
	}
	i *= 8;
	while (i < len)
		buf[i++] = readb(io_base);
}

/* the ECC is computed in software: nothing to start in the controller */
static void orion_ecc_hwctl(struct nand_chip *chip, int mode)
{
}

static int orion_ecc_calculate(struct nand_chip *chip, const uint8_t *buf,
			       uint8_t *code)
{
	return altf_hamming_calculate(buf, chip->ecc.size, code, false);
}

static int orion_ecc_correct(struct nand_chip *chip, uint8_t *buf,
			     uint8_t *read_ecc, uint8_t *calc_ecc)
{
	return altf_hamming_correct(buf, read_ecc, calc_ecc,
				      chip->ecc.size, false);
}

static int orion_nand_attach_chip(struct nand_chip *chip)
{
	struct nand_ecc_ctrl *ecc = &chip->ecc;

	/* what nand_set_ecc_soft_ops() sets for soft Hamming ECC */
	ecc->engine_type = NAND_ECC_ENGINE_TYPE_ON_HOST;
	ecc->placement = NAND_ECC_PLACEMENT_OOB;
	ecc->algo = NAND_ECC_ALGO_HAMMING;
	ecc->size = 256;
	ecc->bytes = 3;
	ecc->strength = 1;
	ecc->hwctl = orion_ecc_hwctl;
	ecc->calculate = orion_ecc_calculate;
	ecc->correct = orion_ecc_correct;

	return 0;
}

static const struct nand_controller_ops orion_nand_ops = {
	.attach_chip = orion_nand_attach_chip,
};

static int orion_nand_probe(struct platform_device *pdev)
{
	struct orion_nand_info *info;
	struct mtd_info *mtd;
	struct nand_chip *nc;
	struct orion_nand_data *board;
	void __iomem *io_base;
	int ret = 0;
	u32 val = 0;

	if (!pdev->dev.of_node)
		return -ENODEV;

	info = devm_kzalloc(&pdev->dev, sizeof(*info), GFP_KERNEL);
	if (!info)
		return -ENOMEM;
	nc = &info->chip;
	mtd = nand_to_mtd(nc);

	nand_controller_init(&info->controller);
	info->controller.ops = &orion_nand_ops;
	nc->controller = &info->controller;

	io_base = devm_platform_ioremap_resource(pdev, 0);
	if (IS_ERR(io_base))
		return PTR_ERR(io_base);

	board = devm_kzalloc(&pdev->dev, sizeof(*board), GFP_KERNEL);
	if (!board)
		return -ENOMEM;
	board->cle = of_property_read_u32(pdev->dev.of_node, "cle", &val) ? 0 : val;
	board->ale = of_property_read_u32(pdev->dev.of_node, "ale", &val) ? 1 : val;
	board->width = of_property_read_u32(pdev->dev.of_node, "bank-width", &val) ? 8 : val * 8;
	if (!of_property_read_u32(pdev->dev.of_node, "chip-delay", &val))
		board->chip_delay = val;

	mtd->dev.parent = &pdev->dev;

	nand_set_controller_data(nc, board);
	nand_set_flash_node(nc, pdev->dev.of_node);
	nc->legacy.IO_ADDR_R = nc->legacy.IO_ADDR_W = io_base;
	nc->legacy.cmd_ctrl = orion_nand_cmd_ctrl;
	nc->legacy.read_buf = orion_nand_read_buf;

	if (board->chip_delay)
		nc->legacy.chip_delay = board->chip_delay;

	if (board->width == 16)
		nc->options |= NAND_BUSWIDTH_16;

	platform_set_drvdata(pdev, info);

	info->clk = devm_clk_get_optional_enabled(&pdev->dev, NULL);
	if (IS_ERR(info->clk))
		return dev_err_probe(&pdev->dev, PTR_ERR(info->clk),
				     "failed to get and enable clock!\n");

	nc->ecc.engine_type = NAND_ECC_ENGINE_TYPE_ON_HOST;

	ret = nand_scan(nc, 1);
	if (ret)
		return ret;

	mtd->name = "orion_nand";
	ret = mtd_device_register(mtd, NULL, 0);
	if (ret)
		nand_cleanup(nc);
	else
		dev_info(&pdev->dev, "Alt-F recovery: NAND with software Hamming ECC\n");

	return ret;
}

static void orion_nand_remove(struct platform_device *pdev)
{
	struct orion_nand_info *info = platform_get_drvdata(pdev);
	struct nand_chip *chip = &info->chip;

	WARN_ON(mtd_device_unregister(nand_to_mtd(chip)));
	nand_cleanup(chip);
}

static const struct of_device_id orion_nand_ecc_of_match[] = {
	{ .compatible = "marvell,orion-nand", },
	{},
};

static struct platform_driver orion_nand_ecc_driver = {
	.probe		= orion_nand_probe,
	.remove_new	= orion_nand_remove,
	.driver		= {
		.name	= "orion_nand_ecc",
		.of_match_table = orion_nand_ecc_of_match,
	},
};
module_platform_driver(orion_nand_ecc_driver);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Orion NAND with software Hamming ECC (Alt-F 2.0RC1 recovery)");
