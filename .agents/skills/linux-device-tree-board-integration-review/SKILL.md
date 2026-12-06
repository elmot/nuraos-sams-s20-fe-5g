---
name: linux-device-tree-board-integration-review
description: >-
  Use when reviewing or authoring Linux Device Tree (.dts / .dtsi) changes for a
  target board and kernel tree. Enforces strict boundary checks on SoC vs. PMIC
  vs. board layering, address/size cells, interrupt specifiers, regulator
  supplies, pin control states, status overrides, and driver binding alignment.
---

# Linux Device Tree Board Integration Review

Use this skill when authoring, migrating, or reviewing Device Tree Source (`.dts` and `.dtsi`) changes for a target board and kernel tree.

## 1. Context & Evidence Boundaries
Before modifying or approving any `.dts` / `.dtsi` node:
1. **Separate Observed Facts from Assumptions:**
   - Every register offset (`reg`), interrupt specifier (`interrupts`), GPIO pin number, regulator voltage range, and clock ID must cite its authoritative source:
     - Target mainline driver source and `Documentation/devicetree/bindings/...`
     - Vendor/downstream board DTS
     - Runtime target inspection (`/sys/firmware/devicetree/base`, `dmesg`, `/sys/kernel/debug/devices_deferred`).
2. **Track Uncertainties Explicitly:**
   - If a property in a downstream vendor DTS has no direct mainline equivalent or its hardware wiring is ambiguous, flag it explicitly rather than guessing silently.

## 2. Hierarchy & Layering Rules (`.dtsi` vs. `.dts`)
Maintain strict separation across Device Tree files:
- **SoC `.dtsi`:**
  - Defines memory-mapped SoC blocks (`reg`), internal SoC interrupts, clocks, resets, cell definitions, and default SoC pinmux groups.
  - Hardware blocks that depend on board-specific wiring or external regulators must default to `status = "disabled";` in the `.dtsi`.
- **PMIC / Companion `.dtsi`:**
  - Defines child sub-nodes under the parent bus, register offsets, internal interrupts, and regulators.
  - Leave board-dependent sub-nodes `status = "disabled";` until enabled and supplied by the board `.dts`.
- **Board `.dts`:**
  - Overrides `status = "okay";` via label references.
  - Supplies board-specific regulator phandles (`*-supply`), board pin control states (`pinctrl-0`, `pinctrl-1`, ...), GPIO assignments, external peripherals, and top-level board glue nodes.

## 3. Technical Validation Checklist
Check every added or modified node against these 7 criteria:

1. **Address & Size Cells (`#address-cells`, `#size-cells`):**
   - Verify the parent bus's `#address-cells` and `#size-cells` match the child `reg` tuple length (always inspect sibling nodes in the same file).
2. **Compatible String & Driver Binding Alignment:**
   - Confirm that the exact `compatible` string exists in `of_device_id` within the target kernel tree and that every property name (`clock-names`, `reset-names`, `interrupt-names`, `*-supply`, `#*-cells`) matches what the driver's `probe()` function parses.
3. **Interrupt Specifiers & Polarity:**
   - Verify interrupt cell count and trigger flags (`IRQ_TYPE_*`) match the referenced `interrupt-parent` controller binding.
4. **Regulator Supply Completeness:**
   - Every regulator requested by `devm_regulator_get*()` or `regulator_bulk_get()` in the target driver must have a matching `<name>-supply = <&reg_phandle>;` in the DT node, and that regulator must be defined and operable.
5. **Clocks & `clock-names`:**
   - Every clock requested by `devm_clk_get(dev, "<name>")` must be present in `clocks` and `clock-names` in the exact order/name expected by the driver, and the clock ID must be implemented in the target clock controller driver.
6. **Pin Control (`pinctrl-names`, `pinctrl-0`, ...):**
   - Active and sleep states must reference valid pinmux child nodes with valid pin names, function names, bias, and drive strength supported by the target pinctrl driver.
7. **Status Overrides & Orphans:**
   - Ensure no node referenced by another enabled node (phandle consumer, PHY, DAI link, bridge, panel, etc.) is left with `status = "disabled";`, as consumer probing will fail or defer indefinitely.
