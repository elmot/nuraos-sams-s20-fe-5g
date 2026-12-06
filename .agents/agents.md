# Running NuraOS on Samsung S20 FE 5G (samsung-r8q) Agent Instructions & Development Plan


## Agent Architecture & Responsibilities

> **Strict Constraint — Minimal C Code Modifications:**


When delegating or executing tasks, divide work across three specialized agent roles:

### 1. `android-dts-researcher` (Kernel & Device Tree Analyst)
- **Scope:** Read-only analysis of downstream Android kernel sources vs. mainline Nura OS kernel sources.
- **Inputs:** Downstream kernel repo and Nura OS kernel tree

### 2. `nura-builder-flasher` (Build & Zero-Touch Deployment Agent)
- **Scope:** Maintains `pmbootstrap` workdir on a main branch, applies kernel patches/DTS changes, compiles the kernel/boot image, and runs unattended flashing/booting.
- **Transport Choice — Hybrid (`fastboot` + USB `ssh`):**
  - **Why both:** `fastboot` is required to boot/flash  `boot.img`, while  `ssh` over USB RNDIS (`172.16.42.1` inside Nura OS) are required to programmatically reboot the device back into `bootloader` (`fastboot`) mode without human button presses.
- **Safety Rule:** Always use `fastboot boot` (`pmbootstrap flasher boot`) during iterative kernel/DTS testing so a kernel panic or hang can recover to a known-good partition or bootloader on reboot (`panic=5` on kernel cmdline). Only run `fastboot flash boot` once a kernel build passes all verification gates.

### 3. `target-verifier` (OS & Hardware Verification Agent)
- **Scope:** Connects to the booted phone over USB networking (`ssh -o ConnectTimeout=5 user@172.16.42.1`) or serial/ADB, runs deterministic health and audio checks, and returns a structured PASS/FAIL report with `dmesg` excerpts.

---

## Remote Script Execution Rule
- **Do NOT use inline `python3 -c '...'` commands** for target inspection, file transfer, or remote execution (every changing inline string breaks prefix-matching command approval and forces manual user confirmation).
- Instead, write a **fixed-name** script (e.g. `.py` or `.sh`), copy it to the target with `scp`, and execute it over `ssh` (or use a fixed-name local runner script reading a fixed command/payload file when only `telnet`/`nc` is available in initramfs).
