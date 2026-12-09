// SPDX-License-Identifier: GPL-2.0-only
#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/of.h>

/* MAX77705 USBC opcode interface: OPCODE_WRITE(0x21) + COMMAND_CONTROL1_WRITE(0x06) + COM_USB(0x09) */
static int max77705_muic_usb_probe(struct i2c_client *client)
{
	const u8 cmd1[3] = { 0x21, 0x06, 0x09 };
	const u8 cmd2[2] = { 0x41, 0x00 };
	int ret;

	ret = i2c_master_send(client, cmd1, sizeof(cmd1));
	if (ret < 0)
		return dev_err_probe(&client->dev, ret, "max77705 muic cmd1 failed\n");

	ret = i2c_master_send(client, cmd2, sizeof(cmd2));
	if (ret < 0)
		return dev_err_probe(&client->dev, ret, "max77705 muic cmd2 failed\n");

	dev_info(&client->dev, "switched max77705 MUIC D+/D- path to AP USB\n");
	return 0;
}

static const struct of_device_id max77705_muic_usb_of_match[] = {
	{ .compatible = "maxim,max77705-muic" },
	{ }
};
MODULE_DEVICE_TABLE(of, max77705_muic_usb_of_match);

static struct i2c_driver max77705_muic_usb_driver = {
	.driver = {
		.name = "max77705-muic-usb",
		.of_match_table = max77705_muic_usb_of_match,
	},
	.probe = max77705_muic_usb_probe,
};
module_i2c_driver(max77705_muic_usb_driver);

MODULE_DESCRIPTION("MAX77705 MUIC USB D+/D- path switch");
MODULE_LICENSE("GPL");
