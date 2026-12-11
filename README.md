# NuraOS for Samsung Galaxy S20 FE 5G (code name `r8q`)

Give your **Samsung Galaxy S20 FE 5G** (`r8q`, Qualcomm Snapdragon 865 / SM8250) a second life as a quiet, compact, native Linux home server. 
Built with [**Nura** (aka **postmarketOS**)](https://nura.eco/) 
on [**Alpine Linux**](https://alpinelinux.org/) 
and running **Linux kernel 7.3.0**, this port is aimed 
at running [**Docker**](https://www.docker.com/) and [**Home Assistant**](https://www.home-assistant.io/)—using a simple 4-step build-and-flash workflow.

> **Disclaimer:** AI was widely used in creating this project. While I do not agree with NuraOS's [AI restrictions](https://docs.nura.eco/policies-and-processes/development/ai-policy.html), I respect them—this repository is maintained as an **independent fork** and is not intended to be upstreamed to mainline NuraOS.

![Phone with HomeAssistant running](sams-s20fe-5g-hass.jpg)
## Intended Use

* **Best suited for:** Always-on home server workloads, Docker containers, and Home Assistant / home automation.
* **Not suited for:** Daily-driver smartphone use.

## Hardware & Display Notes

* **Working:** Display & touch, Wi-Fi, USB networking
* **Likely working:** Battery gauge (probably works)
* **Uncertain:** Bluetooth (not 100% verified yet)
* **Untested:** LEDs, sensors, buttons, cameras, and most other phone peripherals

> **Screen Layout Note:** My test device has a cracked bottom quarter of the screen, 
> so the kiosk script uses an **XRandR 1.5 virtual monitor** (`TOP`) to restrict the X11 display area 
> to the **top 3/4 of the screen** (`1080x1800` at `+0+0`, DPI `192`). 
> If your screen is intact—or cracked in a different area—edit or remove the `xrandr --setmonitor` line in the [hass-kiosk-run](pmaports/main/hass-starter/hass-kiosk-run) launch script inside [`pmaports/main/hass-starter`](pmaports/main/hass-starter) before building.

## What `hass-starter` Includes

Home Assistant setup scripts and service definitions live in [`pmaports/main/hass-starter`](pmaports/main/hass-starter). Running `sudo hass-prepare.sh` expands the root partition, installs Docker, and sets up the following containers and services:

* **Docker containers** (`--network=host`, `--restart=unless-stopped`):
  * **Home Assistant** — `homeassistant`
  * **Mosquitto** — `mosquitto`
  * **Zigbee2MQTT** — `zigbee2mqtt`
  * **OpenThread Border Router** — `otbr`
  * **Matter Server** — `matter-server`
* **System services (OpenRC / systemd):**
  * `docker` — container runtime
  * `homeassistant` — manages the Home Assistant stack
  * `hass-kiosk` — launches **Firefox** in **X11** kiosk mode (`--kiosk`) once Home Assistant is reachable, along with the **Onboard** on-screen keyboard and **XRandR** display configuration
  * `tinydm` — display manager for the X11 kiosk session
  * `networkmanager` & `chronyd` — Wi-Fi and time synchronization

## Setup & Installation Workflow

### Prerequisites

* A Linux computer (**Debian** or **Ubuntu** recommended)
* A Samsung Galaxy S20 FE 5G (Snapdragon 865, codename `r8q`) and an USB-C cable

### A. Build the Image on Your PC

1. Install build tools

```bash
./1_install-tools.sh
```

2. Configure the build:

```bash
./2_config.sh
```

* Set your username (`user` is recommended) and choose a password.
* Under additional packages, select `hass-starter`.

3. Build the image *(takes ~1 hour)*:

```bash
./3_build.sh
```

### B. Prepare the Phone *(while the build runs)*

1. Unlock the bootloader (`r8q` / `SM-G781B`):
   * Follow the **Pre-Install Instructions** in the [LineageOS Wiki for `r8q`](https://wiki.lineageos.org/devices/r8q/install/variant2/) (OEM unlock, Download Mode, and `vbmeta` flashing).
2. Install TWRP & Root (via **Odin** / **TWRP** / **Magisk**):
   * [Official TWRP for Samsung Galaxy S20 FE (`r8q`)](https://twrp.me/samsung/samsunggalaxys20fe.html)
   * [XDA: Official Snapdragon TWRP Support Thread](https://xdaforums.com/t/recovery-official-external-sd-snapdragon-twrp-3-7-1_12-2-for-samsung-galaxy-s20-fe-4g-5g.4646593/)
   * [XDA: `SM-G781B/DS Userdata_AIO` Odin-Flashable TWRP & Root](https://xdaforums.com/t/sm-g780g-sm-g781b-ds-userdata_aio-odin-flashable-to-automatically-remove-encryption-install-twrp-root-use-on-stock-firmware-unlocked-bootloaders.4689996/)
   * [XDA: `afaneh92` S20 FE 5G Snapdragon TWRP & Magisk Guide](https://xdaforums.com/t/recovery-unofficial-twrp-for-galaxy-s20-fe-5g-snapdragon.4188991/)
   * [XDA: Samsung Galaxy S20 FE Forum](https://xdaforums.com/c/samsung-galaxy-s20-fe.11391/)
3. Reboot the phone into **fastboot mode**.

### C. Flash & Boot

1. Flash the image to the phone:

```bash
./4_flash.sh
```

2. Reboot the phone by holding **Vol-** + **Power**.

### D. First-Boot Setup & Home Assistant

1. Connect via SSH over USB

Once the phone has booted, using the password you set earlier:

```bash
ssh user@172.16.42.1
```

2. Connect to Wi-Fi:

```bash
sudo nmtui
```

3. Wait for time sync 
 
Check `date` until it returns the actual current date and time.

4. Run the Home Assistant setup script:

```bash
sudo hass-prepare.sh
```

5. Reboot the phone when it finishes and enjoy your new home server!
