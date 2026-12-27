# Ubuntu 26.04.1 Real-World Troubleshooting Log

This engineering log records concrete packaging, runtime, and workflow issues encountered while migrating to **Ubuntu 26.04.1 LTS** for agentic AI, defensive networking, mobile inspection, and GIS workloads—along with their verified, reproducible fixes.

---

## 1. Bypassing the Firefox Snap Reinstall Loop & Migrating Chrome Data

### Symptom
Running `apt install firefox` on Ubuntu installs a transitional metapackage that silently reinstalls the **Firefox Snap wrapper**. Because the Snap sandbox restricts access to local browser profile directories and native messaging hosts, direct migration from Google Chrome and smooth desktop tool integration fail.

### Root Cause
Ubuntu's default APT priority ranks the Ubuntu archive's transitional Snap wrapper above third-party `.deb` sources unless Mozilla's repository is explicitly pinned higher.

### Resolution
1. Add Mozilla's official APT signing key and repository (`https://packages.mozilla.org/apt`).
2. Create `/etc/apt/preferences.d/mozilla` with **`Pin-Priority: 1000`** so Mozilla's native `.deb` package always overrides Ubuntu's transitional Snap wrapper:
   ```text
   Package: *
   Pin: origin packages.mozilla.org
   Pin-Priority: 1000
   ```
3. Purge the Snap package (`sudo snap remove --purge firefox`) and install native APT Firefox (`sudo apt-get update && sudo apt-get install -y firefox`).
4. Launch the native binary with the migration wizard to import Chrome bookmarks, history, and compatible extensions directly:
   ```bash
   /usr/bin/firefox --migration
   ```

### Verification
Run `apt-cache policy firefox` and confirm the installed candidate originates from `packages.mozilla.org` with priority `1000`, and `which firefox` resolves to `/usr/bin/firefox`.

---

## 2. Modular `kismet-core` Installation Around Obsolete `librtlsdr2`

### Symptom
Installing the monolithic `kismet` metapackage on Ubuntu 26.04.1 fails with broken dependency errors referencing the obsolete **`librtlsdr2`** package (pulled in by SDR capture subpackages).

### Root Cause
Ubuntu 26.04 transitioned RTL-SDR shared libraries beyond `librtlsdr2`, leaving the all-in-one `kismet` metapackage unresolvable when SDR plugins are requested unconditionally.

### Resolution
1. Pre-seed `debconf-set-selections` for non-interactive, non-root packet capture permissions (avoiding interactive curses prompts in automated scripts):
   ```bash
   sudo debconf-set-selections <<'EOF'
   wireshark-common wireshark-common/install-setuid boolean true
   kismet-capture-common kismet-capture-common/install-setuid boolean true
   kismet-capture-common kismet-capture-common/install-users string user
   EOF
   ```
2. Install only the modular Kismet components required for Wi-Fi and Bluetooth inspection—bypassing the broken SDR metapackage dependency completely:
   ```bash
   sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
     kismet-core \
     kismet-capture-linux-wifi \
     kismet-capture-linux-bluetooth
   ```
3. Add the unprivileged user to capture groups (`sudo usermod -aG wireshark,kismet user`) and start a new login session.

### Verification
Confirm `kismet --version` and `id` (showing `wireshark` and `kismet` group membership) succeed without `sudo` for authorized capture interfaces.

---

## 3. Replacing Missing/Outdated `gpxsee` APT Package with Flatpak

### Symptom
Standard APT installation of `gpxsee` fails or pulls an incompatible/missing dependency chain on Ubuntu 26.04.1, blocking GPX/KML track visualization alongside `QGIS` and `Viking`.

### Root Cause
Upstream Qt/GIS library transitions in Ubuntu 26.04 lag or break legacy APT builds of GPXSee.

### Resolution
Use Flathub's maintained Flatpak runtime so GPXSee remains cleanly isolated from host Qt libraries while `QGIS` and `Viking` run natively:
```bash
sudo apt-get install -y flatpak
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub org.gpxsee.GPXSee
```

### Verification
Run `flatpak info org.gpxsee.GPXSee` and launch from the GIS GNOME app folder (configured via `.desktop` launchers and `gsettings`).

---

## 4. Fixing the `mcadb` PyPI Package Name in the Isolated MCP Venv

### Symptom
Attempting to install an Android Debug Bridge MCP server under guessed repository names (such as `adb-mcp` or `mcp-adb`) fails with `No matching distribution found`, or leaves MCP desktop clients unable to locate the executable entrypoint.

### Root Cause
The published PyPI distribution name for the ADB MCP bridge is **`mcadb`**, and Ubuntu 26.04 enforces PEP 668 (`externally-managed-environment`), blocking global `pip install` into system Python.

### Resolution
1. Create a dedicated, PEP 668-compliant virtual environment for all MCP bridges at `/home/user/.local/share/ai-mcp-venv`:
   ```bash
   python3 -m venv /home/user/.local/share/ai-mcp-venv
   /home/user/.local/share/ai-mcp-venv/bin/pip install --upgrade pip
   /home/user/.local/share/ai-mcp-venv/bin/pip install wireshark-mcp mcadb filesystem-mcp
   ```
2. Point the desktop AI client's MCP configuration directly to the explicit venv binary path (`/home/user/.local/share/ai-mcp-venv/bin/mcadb`) as shown in [`../configs/mcp-config-example.json`](../configs/mcp-config-example.json).

### Verification
Confirm `/home/user/.local/share/ai-mcp-venv/bin/mcadb --help` executes cleanly and `adb devices` returns connected authorized test hardware.

---

## 5. Preventing Rolling 5-Hour Session Context Bloat via `progress.md`

### Symptom
Running long, uninterrupted multi-hour debugging threads in flat-rate desktop AI clients (Antigravity, Claude Desktop, ChatGPT Desktop/Codex) rapidly triggers rolling 5-hour usage caps and degrades output precision as thousands of stale terminal logs accumulate in conversation history.

### Root Cause
Every new turn resends the entire conversation context window. Carrying obsolete stack traces, verbose `tshark` dumps, and already-completed setup chatter multiplies token consumption per turn—even under flat-rate consumer plans with rolling rate windows.

### Resolution
1. **Externalize durable state into local markdown:** Maintain a concise handoff file at `/home/user/projects/ubuntu-agentic-ai-workspace/progress.md` recording only:
   - Current objective and constraints
   - Completed milestones (1–2 lines each)
   - Verified commands/configs and active blockers
   - Exact next task
2. **Use modular, single-purpose sessions:** Keep stable workspace conventions in persistent custom instructions, then start a fresh chat session whenever switching phases (e.g., from OS provisioning to MCP testing or PCAP inspection) by pointing the new thread at `progress.md`.
3. **Bound MCP tool outputs:** Enforce packet/line caps (e.g., `MAX_PACKETS_PER_READ=500`) and targeted `tshark`/`ripgrep` filters so raw dumps never flood the prompt window.

### Verification
New sessions reconstruct full task context from `progress.md` in a few hundred tokens, dramatically extending productive runway inside rolling 5-hour windows.
