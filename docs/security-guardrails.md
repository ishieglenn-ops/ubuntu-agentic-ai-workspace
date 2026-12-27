# Security Guardrails, Ethical Capture Rules & Pre-Execution Checklist

Bridging desktop AI clients (Antigravity, Claude Desktop, ChatGPT Desktop/Codex, Gemini Desktop) to local filesystems, Wireshark (`tshark`), and Android Debug Bridge (`adb`) via MCP multiplies engineering velocity—but requires strict boundaries to prevent destructive mistakes, accidental credential exposure, or unauthorized network monitoring.

---

## 1. Workspace & MCP Sandboxing

- [ ] **Isolate MCP servers in a dedicated venv:** Install `wireshark-mcp`, `mcadb`, and `filesystem-mcp` strictly inside `/home/user/.local/share/ai-mcp-venv` rather than system Python.
- [ ] **Enforce least-privilege directory boundaries:** Restrict agent file access to `/home/user/projects/ubuntu-agentic-ai-workspace` (write access scoped to `sandbox/` and `progress.md`) and read-only access to `/home/user/captures` (see [`../configs/agent-permissions.json`](../configs/agent-permissions.json)).
- [ ] **Hard-deny credential and system paths:** Block access to `/home/user/.ssh`, `/home/user/.gnupg`, `/home/user/.aws`, `/home/user/.config`, `/etc`, `/var`, and `/root`.
- [ ] **Disable symlink escapes:** Prevent `filesystem-mcp` and workspace agents from traversing symlinks resolving outside allowed roots.

---

## 2. Ethical Networking, Mobile Forensics & Lab Isolation

- [ ] **Enforce strict capture filters:** Always apply explicit BPF capture filters scoped to an authorized test device (`host <TARGET_IP>` or `ether host <DEVICE_MAC>`) when using Wireshark, `tshark`, or `wireshark-mcp`. Never run unfiltered promiscuous captures on shared or third-party networks.
- [ ] **Restrict active MITM and RF testing to isolated virtual labs:** Run `mitmproxy` / `mitmweb`, wireless protocol experiments, and active frame/RF tests strictly inside isolated **`mac80211_hwsim`** virtual radios, **KVM** isolated networks, or directly connected user-owned test devices (`mydevices` inventory).
- [ ] **Authorize mobile USB debugging explicitly:** Use `adb`, `scrcpy`, `mcadb`, and iOS USB packet capture (`rvi_capture` / `usbmuxd`) only on hardware you own and have explicitly paired.
- [ ] **Keep raw captures out of Git and prompts:** Verify `.gitignore` blocks `*.pcap`, `*.pcapng`, `*.cap`, `*.kismet`, and `*.gpx`. Redact tokens, cookies, and personal identifiers before sharing parsed summaries with cloud LLMs.

---

## 3. Human-in-the-Loop (HITL) Shell Governance

- [ ] **Require explicit approval for state-changing commands:** Keep `require_human_approval: true` enabled; auto-approve only narrow read-only inspection commands (`git status`, `git diff`, `ls`, `rg`, `adb devices`).
- [ ] **Maintain explicit destructive denylists:** Block `rm -rf /`, `rm -rf ~`, `dd`, `mkfs`, `sudo`, `su`, `chmod -R 777`, `git push --force`, and `git reset --hard`.
- [ ] **Forbid remote pipe-to-shell patterns:** Never allow `curl ... | bash` or `wget ... | sh`. Save scripts to `sandbox/` and audit them first.

---

## 4. Pre-Execution Script Audit Checklist

Before executing any AI-generated provisioning or utility script:

- [ ] **Strict shell safety:** Confirm Bash scripts use `#!/usr/bin/env bash` and `set -euo pipefail`.
- [ ] **Static syntax check:** Run `bash -n scripts/setup-env.sh` (and `shellcheck` if available) or `python3 -m py_compile` before execution.
- [ ] **Inspect write/delete targets & quoting:** Confirm variables like `"${WORKSPACE_ROOT}"` and `"${MCP_VENV_DIR}"` are properly quoted and cannot expand to `/` or `/home/user/`.
- [ ] **Verify package & repository provenance:** Confirm APT pinning (`packages.mozilla.org`), Flatpak remotes (`flathub`), and PyPI package names (`wireshark-mcp`, `mcadb`, `filesystem-mcp`) match trusted upstream sources.
- [ ] **Dry-run first:** Test with `./scripts/setup-env.sh --dry-run` before making host changes.

---

## 5. Privacy, Context Hygiene & Recovery

- [ ] **Sanitize shared files and `progress.md`:** Use only `/home/user/`, `<TARGET_IP>`, `<DEVICE_MAC>`, and `YOUR_API_KEY` in tracked files and session state notes.
- [ ] **Protect local secrets:** Keep `.env` at `chmod 600` and never dump environment variables into agent-visible terminal logs.
- [ ] **Review diffs manually before Git operations:** Always inspect changed files before committing or pushing, and immediately rotate `YOUR_API_KEY` at the provider dashboard if a real secret is ever exposed.
