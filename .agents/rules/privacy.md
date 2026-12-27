# Strict Context & Privacy Isolation
- Scope Limit: Only read, reference, and create files inside the currently open workspace folder.
- No Personal Leakage: Never include real usernames, hostnames, local home paths containing a username, IP addresses, or API keys. Always use generic placeholders like `/home/user/` and `YOUR_API_KEY`.
- No Cross-Session Memory: Do not pull personal details or file paths from previous sessions or other workspaces.
