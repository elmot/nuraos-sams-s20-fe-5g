# Samsung Galaxy S20 FE 5G (`samsung-r8q` / `SM-G781B`) Hardware Summary

- **SoC:** Qualcomm `SM8250`
- **Kernel:** `7.2.0` (`linux-postmarketos-qcom-sm8250` `7.2.0_git20261010-r27`, `#28-postmarketos-qcom-sm8250`)
- **Key Storage Partitions:**
  - `/dev/sda23`: `boot` (flashed `boot.img`)
  - `/dev/sda36`: `pmOS_root` (postmarketOS / Nura OS rootfs)
  - `/dev/sda19`: `apnhlos` (Qualcomm split PIL firmware in `/image/`)

---

## Working & Verified Subsystems

### Bluetooth
- **Controller:** `qca6390-bt` on `uart6` (`hci0`).
- **Status:** Verified working (`hci0` firmware download via `linux-firmware-qca` in `device-samsung-r8q/APKBUILD`).

### Buttons
- **Inputs:** `gpio-keys` (Volume Up), `pm8941_pwrkey` (Power), `pm8941_resin` (Volume Down).
- **Status:** Verified working.

### LEDs
- **Rear Flash / Torch:** `ktd2692` (`gpio126` / `gpio117`), exposed at `/sys/class/leds/led` (`CONFIG_LEDS_KTD2692=y`).
- **Status:** Verified working.

### Touchscreen
- **Controller:** `Zinitix Capacitive TouchScreen` (`zinitix,bt541`) @ `0x20` on `i2c-21` (`i2c-gpio-tsp`, `gpio12`/`gpio13`, IRQ `gpio15`).
- **Input Device:** `/sys/class/input/event0` (`CONFIG_TOUCHSCREEN_ZINITIX=y`, `CONFIG_I2C_GPIO=y`).
- **Status:** Verified working.

### Audio & Speakers
- **ADSP (`remoteproc2`):**
  - Split firmware (`adsp.mdt` + `adsp.b00`–`adsp.b20`) on `/dev/sda19` (`/image/`), squashed into `qcom/sm8250/Samsung/r8q/adsp.mbn` (`23,556,260` bytes).
  - Reserved memory: `r8q_adsp_mem` (`0x8a700000`, `0x2c00000` bytes).
  - APR audio services `4:3`, `4:4`, `4:7`, `4:8` register without `pd-mapper` (with `qcom,protection-domain` removed in `0001-arm64-dts-qcom-sm8250-samsung-r8q-abl-boot-fixes.patch`).
- **Speaker Amplifiers:**
  - Dual Cirrus Logic `CS35L41` (`35a40`, Rev `A0`) on I2C bus 11:
    - `cs35l41_r` (`11-0040`, reset `gpio69`)
    - `cs35l41_l` (`11-0041`, reset `gpio75`)
    - Shared IRQ `gpio84`, `vreg_l7a_1p8` (`ldo7`), internal boost (`4100 mA`, `1000 nH`, `15 uF`).
- **Digital Audio Interface:**
  - `PRIMARY_TDM_RX_0` (`mi2s0_sck`/`data0`/`data1`/`ws` on `GPIO_138..141`), `12.288 MHz` BCLK, `DSP_A`, 8 slots x 32-bit.
  - Requires `snd_soc_component_set_sysclk()` in `sound/soc/qcom/sm8250.c` (`0006-ASoC-qcom-sm8250-set-codec-component-sysclk-for-TDM.patch`) to enable the CS35L41 PLL (`CS35L41_PLL_CLK_CTRL`).
- **ALSA:**
  - Card `0 [FE]: sm8250 - Samsung Galaxy S20 FE` (`00-00: MultiMedia1 (*)`).
  - Mixer switch: `'PRIMARY_TDM_RX_0 Audio Mixer MultiMedia1'` -> `on`.
  - Verified with `speaker-test -D hw:0,0 -c 2 -t sine -f 440 -l 1` (`48000Hz, S16_LE, 2ch`) with zero `cs35l41` / `ASoC` errors.
  - Note: `snd-soc-sm8250` and its dependencies are currently built as loadable modules (`=m`).

---

## I2C Buses & Sensors

### AP I2C Scan Summary
- `i2c-0`: active
- `i2c-11`: `11-0040`, `11-0041` (`cs35l41` speaker amps)
- `i2c-13` (`Geni-I2C`, `i2c@a94000`): `0x29` (rear ALS `ams,tcs3407`)
- `i2c-15`: active
- `i2c-20`: `0x20` (`a96t3x6` grip sensor)
- `i2c-21` (`i2c-gpio-tsp`): `0x20` (`zinitix,bt541` touchscreen)

### Rear ALS (`ams,tcs3407` @ `0x29` on `i2c-13`)
- **Hardware:** `i2c@a94000` (`qupv3_se13_i2c`), address `0x29`, IRQ on TLMM `gpio157`, `pm8150_l16` (`1.8V`) in Samsung `optics_r8q_r03.dtsi`.
- **Status:** Device ACKs on `i2c-13`, but no kernel driver is bound (`13-0029` absent). Mainline `7.2.0` lacks an `ams,tcs3407` driver (Samsung's `drivers/optics/tcs3407.c` is a misc char/`ioctl` driver), and the node is not yet in the mainline `samsung-r8q` DTS.

### Front Light, Proximity, Barometer & IMU (SLPI `5c00000.remoteproc`)
- **Architecture:** Wired to the SSC (Snapdragon Sensor Core) buses owned by the **SLPI** DSP (`remoteproc0`, `slpi`), not AP Linux I2C/SPI.
- **Current Kernel / DT State:**
  - Reserved memory `r8q_slpi_mem` (`0x89200000`, `0x1500000` bytes) and `CONFIG_QCOM_FASTRPC=y` are configured.
  - `remoteproc0` expects `qcom/sm8250/Samsung/r8q/slpi.mbn` and is currently `offline` (firmware not yet pushed).
- **Firmware on `/dev/sda19` (`apnhlos`):**
  - `/image/slpi.mdt` (`8.2K`) + `slpi.b00`–`slpi.b20`, plus `slpir.jsn` and `slpius.jsn` (PD descriptors).
- **Remaining Bring-up:** Squash `slpi.mdt` + `slpi.b00..b20` into `slpi.mbn`, and run userspace SSC/QMI/FastRPC services (`libssc` + `iio-sensor-proxy`, `pd-mapper`, and `tqftpserv`/`rmtfs` if needed).

---

## Cameras
- **Status:** Surveyed (`camss@ac6a000`, `cci0` / `cci1`); not yet configured or tested.
