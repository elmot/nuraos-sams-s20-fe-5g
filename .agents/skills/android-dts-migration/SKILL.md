---
name: android-dts-migration
description: >-
  Use when analyzing downstream Android / vendor Device Tree files and migrating
  board, SoC, PMIC, bus, regulator, clock, pinctrl, interrupt, or peripheral DTS
  fragments to mainline Linux.
---

# Generic Android-to-Mainline Linux DTS Migration

Use this skill whenever extracting hardware parameters from a downstream Android/vendor kernel tree and porting them to a mainline Linux Device Tree.

## 1. Evidence-Based Migration Workflow

Never copy downstream vendor DTS nodes verbatim. Vendor kernels routinely combine multiple hardware blocks into monolithic bindings, use out-of-tree property names, or rely on vendor-specific drivers.

Always cross-reference three authoritative sources:
1. **Downstream Vendor DTS / Overlays:** Extract physical board wiring — bus attachment, `reg` addresses, GPIO numbers and polarities, interrupt pins and trigger flags, regulator rail mappings and voltage limits, pinmux/drive-strength/bias settings, and reserved-memory regions.
2. **Mainline Bindings & Driver Source:** Inspect `Documentation/devicetree/bindings/` and the target mainline driver (`of_device_id`, `of_property_*`, `device_property_*`, `devm_regulator_*`, `devm_clk_*`, `devm_gpiod_*`, `pinctrl_*`) for exact `compatible` strings, required/optional properties, cell counts, and supply/clock/reset names.
3. **Runtime / Bootloader Inspection:** Check the live device tree (`/sys/firmware/devicetree/base`), kernel logs (`dmesg`), deferred probes (`/sys/kernel/debug/devices_deferred`), GPIO/regulator/clock debugfs, and bus scans to see what the bootloader already initializes or injects and why devices fail or defer.

## 2. Hierarchy, Layering & Bootloader Interaction

Maintain strict separation across Device Tree layers:
- **SoC `.dtsi`:** Memory-mapped on-SoC blocks, internal interrupts, clock/reset controllers, default pinmux groups, and `#*-cells` definitions. Blocks depending on board wiring or external rails default to `status = "disabled";`.
- **PMIC / Companion `.dtsi`:** Sub-nodes under the parent bus controller with bus-appropriate `reg`, internal interrupts, regulators, and shared peripherals, defaulting to `status = "disabled";` when board-dependent.
- **Board `.dts`:** Enables used blocks (`status = "okay";`), attaches board-specific `*-supply`, `pinctrl-*`, GPIOs, external bus peripherals, top-level glue nodes, and board-specific `reserved-memory`.

Watch for bootloader-injected or bootloader-patched nodes (e.g., `/memory`, `/reserved-memory`, `/chosen`, display framebuffer nodes, or device-tree overlay sinks):
- Verify that mainline `/reserved-memory` regions do not overlap or conflict with bootloader/firmware memory maps; override or delete conflicting regions in the board `.dts` when needed.
- Account for regulators, clocks, or framebuffers left active by the bootloader (e.g., `regulator-boot-on` / `regulator-always-on` or IOMMU/display handoff).

## 3. Generic Property-by-Property Translation Rules

### A. `compatible` & Driver Splitting
- A single downstream vendor node often maps to multiple mainline nodes (e.g., controller + PHY, controller + external IC, panel + backlight, or separate sub-devices).
- Confirm every `compatible` string exists in the target mainline kernel's `of_device_id` table.

### B. `reg`, `#address-cells`, and `#size-cells`
- Match every child `reg` tuple to its parent bus's `#address-cells` and `#size-cells`.
- Check `reg-names` and register-block lengths against the mainline binding rather than assuming downstream offsets/sizes match.

### C. Regulators (`*-supply`)
- Map downstream supply properties and voltage constraints (`regulator-min-microvolt`, `regulator-max-microvolt`) to the exact `<name>-supply` property names requested by the mainline driver.
- Verify that every referenced regulator node exists, is enabled, and supports the required voltage range.

### D. Clocks & Resets
- Translate downstream clock/reset properties to mainline controller phandles and the exact `clock-names` / `reset-names` expected by the mainline driver.
- Confirm that every referenced clock/reset ID is actually implemented in the target mainline controller driver.

### E. GPIOs & Interrupts
- Preserve physical pin numbers, active polarity (`GPIO_ACTIVE_HIGH` / `GPIO_ACTIVE_LOW`), and IRQ trigger types (`IRQ_TYPE_*`) from the vendor DTS.
- Convert legacy vendor GPIO properties (`*-gpio`, custom flags) to standard mainline `*-gpios` and `interrupts` / `interrupt-parent` (or `interrupts-extended`) bindings.

### F. Pin Control (`pinctrl-names`, `pinctrl-0`, ...)
- Verify exact pin names, mux functions, pull biases, and drive strengths against the mainline pinctrl driver.
- Match `pinctrl-names` (e.g., `"default"`, `"sleep"`, `"active"`, `"idle"`) to the state names requested by the target driver.

### G. Reserved Memory & Firmware / Co-processors
- Align `memory-region` phandles and address/size ranges with the device's actual firmware memory map.
- Check whether firmware loading, `firmware-name`, or companion service properties match what the target kernel and userspace/initramfs provide.

## 4. Pre-Flash Verification

Before flashing a modified Device Tree:
1. Compile the `.dtb` with zero syntax, label, or type warnings.
2. When debugging overrides or overlays, decompile the final `.dtb` (`dtc -I dtb -O dts`) and verify:
   - Expected nodes are present with `status = "okay";`.
   - No unresolved phandles (`0xffffffff`) exist on `clocks`, `resets`, `*-supply`, `*-gpios`, `pinctrl-*`, `memory-region`, or cross-node references.
   - `/reserved-memory` ranges have no unintended overlaps.
