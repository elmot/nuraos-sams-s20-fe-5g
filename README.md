# NuraOS for Samsung Galaxy S20 FE 5G (code name `r8q`)

Give your **Samsung Galaxy S20 FE 5G** (`r8q`, Qualcomm Snapdragon 865 / SM8250) a second life as a quiet, compact, native Linux home server. 
Built with [**Nura** (aka **postmarketOS**)](https://nura.eco/) 
on [**Alpine Linux**](https://alpinelinux.org/) 
and running **Linux kernel 7.3.0**, this port is aimed 
at running [**Docker**](https://www.docker.com/) and [**Home Assistant**](https://www.home-assistant.io/)—ready to flash from prebuilt GitHub Releases using `fastboot` (or build from source—see [DEVELOPMENT.md](DEVELOPMENT.md)).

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
> If your screen is intact—or cracked in a different area—edit or remove the `xrandr --setmonitor` line in `/usr/libexec/hass-kiosk-run` on the phone (or before building; see [DEVELOPMENT.md](DEVELOPMENT.md)).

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

* A **Samsung Galaxy S20 FE 5G** (Snapdragon 865, codename `r8q`) with an **unlocked bootloader**, **root**, and **TWRP** installed, plus a USB-C cable
* **[Android SDK Platform Tools](https://developer.android.com/tools/releases/platform-tools)** (`fastboot` / `adb`) installed on your PC (Linux, macOS, or Windows)
* **Windows only:** **[Samsung Android USB Driver](https://developer.samsung.com/android-usb-driver)** installed so Windows detects the phone over USB
* A `.7z` extractor (such as [7-Zip](https://www.7-zip.org/) on Windows or `7z` on Linux/macOS)

### A. Prepare the Phone

An **unlocked, rooted phone with TWRP** is required before flashing:

1. Unlock the bootloader (`r8q` / `SM-G781B`):
   * Follow the **Pre-Install Instructions** in the [LineageOS Wiki for `r8q`](https://wiki.lineageos.org/devices/r8q/install/variant2/) (OEM unlock, Download Mode, and `vbmeta` flashing).
2. Install TWRP & Root (via **Odin** / **TWRP** / **Magisk**):
   * [Official TWRP for Samsung Galaxy S20 FE (`r8q`)](https://twrp.me/samsung/samsunggalaxys20fe.html)
   * [XDA: Official Snapdragon TWRP Support Thread](https://xdaforums.com/t/recovery-official-external-sd-snapdragon-twrp-3-7-1_12-2-for-samsung-galaxy-s20-fe-4g-5g.4646593/)
   * [XDA: `SM-G781B/DS Userdata_AIO` Odin-Flashable TWRP & Root](https://xdaforums.com/t/sm-g780g-sm-g781b-ds-userdata_aio-odin-flashable-to-automatically-remove-encryption-install-twrp-root-use-on-stock-firmware-unlocked-bootloaders.4689996/)
   * [XDA: `afaneh92` S20 FE 5G Snapdragon TWRP & Magisk Guide](https://xdaforums.com/t/recovery-unofficial-twrp-for-galaxy-s20-fe-5g-snapdragon.4188991/)
   * [XDA: Samsung Galaxy S20 FE Forum](https://xdaforums.com/c/samsung-galaxy-s20-fe.11391/)
3. Reboot the phone into **fastboot mode**.

### B. Download & Extract the Release Images

1. Download the latest `samsung-r8q-images-*.7z` archive from the repository's **Releases** page (and optionally verify it against `SHA256SUMS.txt`).
2. Extract the `.7z` archive into a local folder—it contains `boot.img` and `samsung-r8q.img`.

### C. Flash with `fastboot` & Boot

1. Connect the phone in **fastboot mode** via USB-C and verify it is detected:

```bash
fastboot devices
```

2. Flash the boot and rootfs images from the extracted folder:

```bash
fastboot flash boot boot.img
fastboot flash userdata samsung-r8q.img
```

3. Reboot the phone (`fastboot reboot` or hold **Vol-** + **Power**).

### D. First-Boot Setup & Home Assistant

1. Connect via SSH over USB

Once the phone has booted, connect using the default credentials (`user`, password `147147` for prebuilt GitHub Releases—change it afterwards with `passwd`):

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

## Building from Source & Development

To build custom images locally using the helper scripts (`1_install-tools.sh` – `4_flash.sh`) or modify packages, see [DEVELOPMENT.md](DEVELOPMENT.md).
