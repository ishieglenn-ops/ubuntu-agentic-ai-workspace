# Hybrid Ubuntu 26.04.1 Agentic AI & Security Workstation

A reproducible, recruiter-ready engineering reference documenting a **Windows 11 → Ubuntu 26.04.1 LTS** dual-laptop migration (**HP 15-fc0204nr** and **ASUS**) designed for **multi-AI desktop orchestration**, **Model Context Protocol (MCP) tool integration**, **defensive network/mobile inspection**, and **JEDEC/PCIe hardware optimization**.

---

## Problem

Running modern AI coding agents alongside defensive networking, mobile forensics, and GIS workloads on consumer Windows laptops introduces four compounding bottlenecks:

1. **Virtualization Overhead & Unpredictable API Billing:** Running Linux security and Python tooling inside Windows 11 WSL2 adds I/O, USB passthrough, and memory overhead—while metered cloud API billing quickly spikes during deep debugging sessions compared to flat-rate desktop subscriptions.
2. **Hardware Ceilings on Consumer Laptops:** Integrated Radeon graphics share system memory (UMA), making local 12B+ LLM inference impractical alongside IDEs, KVM instances, and packet analyzers. Meanwhile, OEM BIOS restrictions (such as HP's lack of XMP support) and Intel CNVio2 wireless locks cause silent downclocking or failed upgrades if parts are not matched to platform specs.
3. **Ubuntu 26.04 Packaging & Session-Context Friction:** Default Snap sandboxing breaks browser profile migrations, monolithic security metapackages (`kismet`) break on obsolete dependencies (`librtlsdr2`), and long single-thread AI chats exhaust rolling 5-hour session context windows.
4. **Agent Blast Radius & Capture Ethics:** Bridging AI clients directly to local filesystems, Wireshark (`tshark`), and Android Debug Bridge (`adb`) requires strict directory scoping, human-in-the-loop (HITL) shell approval, and ethical network capture guardrails.

---

## Architecture & Solution

This workstation replaces WSL2 with native **Ubuntu 26.04.1 LTS** across an integrated hybrid architecture:

- **Native Multi-AI Desktop Layer (Flat-Rate Subscriptions):** Runs **Google Antigravity**, **Anthropic Claude Desktop** (with KVM support), **ChatGPT Desktop / Codex** (`chatgpt_amd64.deb`), and **Gemini Desktop** natively—offloading heavy reasoning to cloud models while reserving local Ryzen 7 CPU cores and 32 GB JEDEC RAM for deterministic tooling, virtualization, and analysis.
- **Isolated MCP Bridge Layer (`/home/user/.local/share/ai-mcp-venv`):** Connects desktop AI clients to local diagnostic tools via an isolated Python virtual environment hosting **`wireshark-mcp`** (`tshark`), **`mcadb`** (Android Debug Bridge), and **`filesystem-mcp`**—configured strictly through least-privilege policies.
- **Defensive Networking, Mobile Forensics & GIS Stack:** Pre-seeded non-root **Wireshark/tshark**, modular **Kismet** (`kismet-core`, `kismet-capture-linux-wifi`, `kismet-capture-linux-bluetooth`), Android (`adb`, `scrcpy`) and iOS USB packet capture (`rvi_capture`, `usbmuxd`), **`mitmproxy`/`mitmweb`** (confined to virtual labs), and GIS analysis (**QGIS**, **Viking**, **GPXSee** Flatpak), paired with an un-sandboxed APT-pinned **Firefox** (`Pin-Priority: 1000`), custom shell helpers (`tools`, `mydevices` via `arp-scan`), `.desktop` launchers, and 5 organized GNOME app folders via `gsettings`.
- **Context & Token State Hygiene:** Replaces monolithic chat threads with modular sessions backed by persistent custom instructions and a local markdown handoff ledger (`/home/user/projects/ubuntu-agentic-ai-workspace/progress.md`), preventing rolling 5-hour window exhaustion.
- **Targeted HP 15-fc0204nr Hardware Upgrade:** Pairs the **AMD Ryzen 7 5825U (8c/16t)** with **32 GB (2 × 16 GB) PNY JEDEC DDR4-3200 CL22 1.2V RAM**, a **1 TB PCIe Gen 4 NVMe SSD** saturating the motherboard's PCIe Gen 3 ×4 ceiling (~3,500 MB/s), and an **Intel Wi-Fi 6E AX210NGW** (standard PCIe/USB interface for full AMD + Linux `iwlwifi` support).

```mermaid
flowchart LR
    Dev["Developer (Human-in-the-Loop)"] -->|"Modular sessions + progress.md state"| Clients["Multi-AI Desktop Clients (Antigravity, Claude, ChatGPT/Codex, Gemini)"]
    Clients -->|"Heavy reasoning (Flat-rate Cloud)"| Cloud["Cloud LLM Services"]
    Clients -->|"MCP stdio / JSON-RPC"| Venv["Isolated MCP Venv (/home/user/.local/share/ai-mcp-venv)"]
    Venv -->|"wireshark-mcp"| Net["Wireshark / tshark + Modular Kismet"]
    Venv -->|"mcadb"| Mobile["Android (adb/scrcpy) & iOS (rvi_capture/usbmuxd)"]
    Venv -->|"filesystem-mcp"| Policy["Permission Boundary (configs/agent-permissions.json)"]
    Policy -->|"Allowed Workspace Only"| Sandbox["Project Workspace (/home/user/projects/ubuntu-agentic-ai-workspace)"]
    Net -.->|"Strict host/MAC filters & KVM/mac80211_hwsim only"| Lab["Isolated Virtual Lab & Owned Devices"]
```

---

## Repository Contents

| Path | Purpose |
| :--- | :--- |
| [`README.md`](README.md) | End-to-end architecture overview, Windows-to-Ubuntu 26.04.1 migration summary, and quick start. |
| [`scripts/setup-env.sh`](scripts/setup-env.sh) | Executable, non-interactive Bash provisioning template (Firefox APT pinning, `debconf` pre-seeding for Wireshark/modular Kismet, MCP venv, sandbox + `progress.md` init). |
| [`configs/mcp-config-example.json`](configs/mcp-config-example.json) | Sanitized MCP client configuration wiring `wireshark-mcp`, `mcadb`, and `filesystem-mcp` with `/home/user/` paths. |
| [`configs/agent-permissions.json`](configs/agent-permissions.json) | Least-privilege agent policy covering workspace read/write boundaries, HITL shell approval, and ethical network capture rules. |
| [`docs/hardware-benchmarks.md`](docs/hardware-benchmarks.md) | HP 15-fc0204nr upgrade engineering notes (32 GB JEDEC CL22 DDR4, Gen 3 vs Gen 4 NVMe trade-offs, Intel AX210 vs CNVio2, HP BIOS memory training). |
| [`docs/troubleshooting-log.md`](docs/troubleshooting-log.md) | Real-world Ubuntu 26.04.1 fixes (Firefox Snap loop, modular Kismet vs `librtlsdr2`, GPXSee Flatpak, `mcadb` PyPI name, 5-hour context bloat). |
| [`docs/security-guardrails.md`](docs/security-guardrails.md) | Practical checklist for sandboxing AI agents, enforcing ethical RF/MITM lab boundaries, and auditing scripts pre-execution. |
| [`.gitignore`](.gitignore) | Blocks `.env`, packet captures (`*.pcap`, `*.pcapng`), keys (`*.key`, `*.pem`), local logs, and caches from Git. |
| [`.env.example`](.env.example) | Sanitized environment placeholders (`YOUR_API_KEY`, `/home/user/` paths, and ethical capture filter defaults). |

---

## Quick Start

### 1. Clone the repository and prepare local environment variables

```bash
git clone https://github.com/ishieglenn-ops/ubuntu-agentic-ai-workspace.git
cd ubuntu-agentic-ai-workspace
cp .env.example .env
chmod 600 .env
# Edit .env locally and replace YOUR_API_KEY placeholders (never commit .env)
```

### 2. Inspect and dry-run the Ubuntu 26.04.1 provisioning script

Audit [`scripts/setup-env.sh`](scripts/setup-env.sh) before execution and preview every command with `--dry-run`:

```bash
chmod +x scripts/setup-env.sh
./scripts/setup-env.sh --dry-run
./scripts/setup-env.sh
```

The script performs non-interactive provisioning:
- Pins Mozilla's official APT repository (`Pin-Priority: 1000`) and removes the Firefox Snap wrapper.
- Pre-seeds `debconf-set-selections` for non-root Wireshark and modular `kismet-core` + Wi-Fi/Bluetooth capture helpers (avoiding the broken `librtlsdr2` dependency).
- Builds `/home/user/.local/share/ai-mcp-venv` with `wireshark-mcp`, `mcadb`, and `filesystem-mcp`.
- Initializes the sandboxed workspace and a starter `progress.md` session state file.

### 3. Wire MCP bridges into desktop AI clients

Copy the relevant server definitions from [`configs/mcp-config-example.json`](configs/mcp-config-example.json) into your desktop client configuration (Antigravity, Claude Desktop, or ChatGPT Desktop/Codex) and apply the directory and shell guardrails from [`configs/agent-permissions.json`](configs/agent-permissions.json).

### 4. Review hardware, troubleshooting, and security playbooks

- Hardware upgrade specs & BIOS training: [`docs/hardware-benchmarks.md`](docs/hardware-benchmarks.md)
- Ubuntu 26.04.1 fixes & workflow hygiene: [`docs/troubleshooting-log.md`](docs/troubleshooting-log.md)
- Agent sandboxing & ethical capture checklist: [`docs/security-guardrails.md`](docs/security-guardrails.md)

---

## Key Takeaways

- **Native Linux unlocks full hardware and USB fidelity:** Moving off Windows 11 + WSL2 eliminates virtualization friction for USB mobile debugging (`adb`, `scrcpy`, `usbmuxd`/`rvi_capture`), KVM virtualization, and non-root packet capture.
- **Deterministic local tools + flat-rate cloud reasoning scale cleanly:** Isolating MCP bridges inside `/home/user/.local/share/ai-mcp-venv` and tracking state in `progress.md` delivers repeatable multi-agent workflows without API bill shock or 5-hour context exhaustion.
- **Platform-aware hardware selection avoids hidden traps:** Matching JEDEC DDR4-3200 CL22 modules to HP's non-XMP BIOS, using a Gen 4 NVMe to saturate Gen 3 ×4 cost-effectively, and picking an Intel AX210NGW over CNVio2 yields maximum reliability on AMD Ryzen laptops.
- **Defense-in-depth is built into the workflow:** Strict workspace allowlists, HITL shell approval, host/MAC capture filters, and `mac80211_hwsim`/KVM lab isolation keep powerful AI + security tooling safe and auditable.
