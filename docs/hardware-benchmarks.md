# Hardware Architecture & HP 15-fc0204nr Upgrade Engineering Notes

This document details the hardware profile, component selection trade-offs, and BIOS bring-up procedure for the **HP 15-fc0204nr** primary Ubuntu 26.04.1 LTS workstation (paired with an auxiliary ASUS laptop in a dual-machine Linux workflow).

---

## 1. Platform Baseline & Hybrid Compute Rationale

| Subsystem | HP 15-fc0204nr Specification | Workstation Role |
| :--- | :--- | :--- |
| **CPU** | AMD Ryzen 7 5825U (8 cores / 16 threads, Zen 3) | High multi-core throughput for KVM guests, `tshark` dissection, `ripgrep`, Python MCP servers, and QGIS rendering. |
| **GPU** | Integrated AMD Radeon Graphics (UMA shared RAM) | Ideal for Wayland/GNOME desktop acceleration; lacks discrete VRAM for sustained local 12B+ LLM inference. |
| **Memory (Upgraded)** | 32 GB (2 × 16 GB) PNY Performance DDR4-3200 CL22 1.2V | Eliminates swap thrashing across multi-AI desktop clients, KVM, packet analyzers, and GIS tools. |
| **Storage (Upgraded)** | 1 TB M.2 2280 PCIe Gen 4 NVMe (Kingston NV3 / WD Blue SN5100) | Saturates the motherboard's PCIe Gen 3 ×4 ceiling (~3,500 MB/s) cost-effectively. |
| **Wireless (Upgraded)** | Intel Wi-Fi 6E AX210NGW (M.2 2230, PCIe/USB) | Full AMD Ryzen compatibility and mature mainline Linux `iwlwifi` support. |

### Why Hybrid Cloud Offloading Beats Local 12B+ Models Here
Because the Ryzen 7 5825U's integrated Radeon GPU shares system RAM (Unified Memory Architecture), running quantized 12B+ local models alongside KV caches consumes 10–16+ GB of memory and drives sustained thermal throttling. Offloading frontier reasoning to **flat-rate desktop AI subscriptions** (Google Antigravity, Anthropic Claude Desktop, ChatGPT Desktop/Codex, Gemini Desktop) leaves local CPU cores and 32 GB of RAM free for deterministic verification, KVM virtualization, and live packet/mobile analysis.

---

## 2. Memory Upgrade: 32 GB JEDEC DDR4-3200 CL22 Timing Lock

### Selected Kit
- **PNY Performance 32 GB (2 × 16 GB) DDR4-3200 MHz, CL22, 1.2V, Non-ECC, Unbuffered SODIMM**

### Why JEDEC CL22 1.2V Instead of XMP Kits
Consumer HP laptop firmware does **not** expose Intel XMP / AMD EXPO overclocking toggles in BIOS:
- Enthusiast SODIMM kits that advertise 3200 MHz via **XMP at 1.35V** typically store a conservative fallback **JEDEC profile (2133, 2400, or 2666 MHz at 1.2V)** in SPD.
- When installed in an HP 15-fc0204nr, XMP-dependent modules silently downclock to their fallback JEDEC speed—reducing integrated Radeon GPU memory bandwidth and CPU memory throughput.
- Choosing a true **JEDEC-native 3200 MT/s CL22 @ 1.2V** kit guarantees full dual-channel 3200 MT/s operation out of the box with zero BIOS tuning.

### ESD Safety & HP BIOS Memory Training Procedure
HP AMD laptops perform an extended initial DDR4 memory-training cycle after a capacity or rank change. Follow this sequence to avoid false "no-POST" troubleshooting:

1. **Power down completely** (`shutdown -h now`), unplug AC power, and remove the bottom chassis cover.
2. **Disconnect the internal battery cable** from the motherboard before touching SODIMM or M.2 slots.
3. **Discharge residual capacitance** by holding the power button for 15–20 seconds while grounded (ESD-safe surface/strap).
4. **Seat both 16 GB SODIMMs** cleanly at a 30° angle until the side retention clips lock.
   - *Single-stick fallback:* If a fresh dual-stick install stalls on first POST, install **one 16 GB stick in Slot 1**, complete a single BIOS training boot into UEFI/OS, power down, disconnect the battery, and then install the second 16 GB stick.
5. **Reconnect the battery and AC adapter** and power on. Expect a **30–90 second black screen** (potentially with 1–2 automatic power cycles and a CMOS/memory-change prompt) while the AMD PSP trains DDR4-3200 timings. Do **not** interrupt power during training.
6. **Verify speed and dual-channel configuration in Ubuntu 26.04.1:**

```bash
sudo dmidecode -t memory | grep -E "Size:|Configured Memory Speed:|Type:|Part Number:"
free -h
```

Confirm both slots report `16 GB` and `Configured Memory Speed: 3200 MT/s`.

---

## 3. Storage Upgrade: PCIe Gen 3 ×4 vs. Gen 4 NVMe Trade-Offs

### Selected Drives
- **1 TB M.2 2280 PCIe Gen 4 NVMe SSD** (e.g., **Kingston NV3** or **WD Blue SN5100**)
- **USB-C 3.2 Gen 2 M.2 NVMe Enclosure** (10 Gbps) for direct block-level drive cloning prior to internal swap

### Pricing & Throughput Trade-Off Analysis

| Metric | Discontinued PCIe Gen 3 NVMe | Modern PCIe Gen 4 NVMe in Gen 3 ×4 Slot |
| :--- | :--- | :--- |
| **Motherboard Slot Limit** | PCIe Gen 3 ×4 (~3,500 MB/s practical max) | PCIe Gen 3 ×4 (~3,500 MB/s practical max) |
| **Sequential Throughput** | ~2,400–3,400 MB/s | Consistently saturates ~3,400–3,500 MB/s ceiling |
| **Market Pricing (1 TB)** | Frequently inflated due to end-of-life scarcity | Lower street price with current-gen controllers |
| **Thermal / Power Behavior** | Often runs closer to peak power at max speed | Runs well below peak thermal envelope when capped at Gen 3 link speeds |
| **Forward Reuse** | Limited to Gen 3 speeds in future laptops | Immediately unlocks Gen 4 speeds if moved to a newer host |

### Drive Cloning Workflow
Using a USB-C 3.2 Gen 2 enclosure allows cloning the existing Ubuntu 26.04.1 NVMe partition layout (or performing a clean install and migrating `/home/user/`) before opening the chassis—then repurposing the original OEM SSD inside the USB-C enclosure as fast portable backup storage.

---

## 4. Wireless Upgrade: Intel Wi-Fi 6E AX210NGW vs. CNVio2

### Selected Card
- **Intel Wi-Fi 6E AX210NGW (M.2 2230, Key A+E, standard PCIe for Wi-Fi + USB for Bluetooth 5.3)**

### Why AX210NGW Instead of AX201 / AX211 (CNVio2)
Intel manufactures two visually similar M.2 2230 wireless card families that are **not** electrically interchangeable on AMD platforms:

| Card Model | Bus Interface | AMD Ryzen 7 5825U Compatibility | Ubuntu 26.04.1 Driver Support |
| :--- | :--- | :--- | :--- |
| **Intel AX201 / AX211** | **CNVio2** (offloads MAC/PHY logic into Intel PCH silicon) | **Incompatible** — fails to enumerate or prevents POST on AMD boards | N/A on AMD hosts |
| **Intel AX210NGW** | **Standard PCIe (Wi-Fi) + USB (BT)** | **Fully Compatible** — self-contained radio/MAC | Native mainline Linux `iwlwifi` + `btusb` |

### Verification in Ubuntu 26.04.1
```bash
lspci -nnk | grep -A3 -i network
iw dev
```

---

## 5. Steady-State Memory Budget: 16 GB Baseline vs. 32 GB Upgraded

| Workload Component | 16 GB Stock Footprint | 32 GB Upgraded Footprint |
| :--- | :--- | :--- |
| Ubuntu 26.04.1 Desktop + GNOME + Core Services | 2.0 – 2.5 GB | 2.0 – 2.5 GB |
| Integrated Radeon UMA Framebuffer | 0.5 – 2.0 GB | 1.0 – 2.0 GB |
| Multi-AI Desktop Clients (Antigravity, Claude, ChatGPT, Gemini) | 2.5 – 4.0 GB | 3.0 – 4.5 GB |
| Un-sandboxed APT Firefox + Dev Docs | 2.0 – 3.0 GB | 2.5 – 4.0 GB |
| Defensive Networking / Mobile / GIS (`Wireshark`, `QGIS`, `mitmweb`, `scrcpy`) | 1.5 – 3.0 GB | 2.0 – 4.5 GB |
| KVM Guest / Isolated Virtual Lab (`mac80211_hwsim` / Claude KVM) | Tight / Swap-prone | 4.0 – 8.0 GB comfortable |
| Python MCP Venv (`wireshark-mcp`, `mcadb`, `filesystem-mcp`) | 0.2 – 0.5 GB | 0.2 – 0.5 GB |
| **Total Active Working Set** | **8.7 – 15.0 GB (Tight under KVM)** | **14.7 – 26.0 GB (~6–17 GB free headroom)** |
