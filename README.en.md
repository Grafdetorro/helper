# Helper

> **Version 1.0.0-h-beta.1 — beta.** Errors and minor behavior changes are possible until 1.0.0. See what's new in [CHANGELOG.md](CHANGELOG.md) and the release process in [RELEASING.md](RELEASING.md). Русская версия: [README.md](README.md).

## What it is

A web panel for looking after a Linux server: monitoring, error analysis, Telegram notifications and commands, an AI agent. One install script, no Docker and no external services: the panel is a handful of Python files using only the standard library, running as a single systemd service.

Helper is a single window for the [Telemt-Panel](https://github.com/amirotin/telemt_panel) and [WEB-oc-Panel](https://github.com/Grafdetorro/web-ocserv-panel) control panels: they listen on `127.0.0.1` only (no ports exposed), while Helper provides login and HTTPS — both panels open as its tabs, behind a single password. `helper.sh` can install the panels and wire them up itself (see "Panels managed by Helper"). Without Helper both panels work standalone.

## Screenshots

| Status | Settings | Firewall |
| --- | --- | --- |
| [![Status](screenshots/helper_1_status.png)](screenshots/helper_1_status.png) | [![Settings](screenshots/helper_2_settings.png)](screenshots/helper_2_settings.png) | [![Firewall](screenshots/helper_3_firewall.png)](screenshots/helper_3_firewall.png) |

## Tabs

| Tab | Contents |
| --- | --- |
| Status | Health summary: errors / warnings / OK. Live server resources (CPU, memory, disk, load average — a point every 5 seconds, one hour of history). Problem cards with "what it means" and "what to do", a "Check now" button. Firewall: a plain-language summary and an iptables rules table |
| Telemt | Telemt-Panel embedded as a tab (appears after integration) |
| W-oc-P | WEB-oc-Panel embedded as a tab (appears after integration) |
| Settings | Themes, domains for HTTPS checks, the Telegram bot, the AI API, the certificate, the list of monitored services, server users and their rights, the RF-server agent line |
| Logs | "Find errors of the last 24 hours": log messages grouped by meaning, with explanations and fix options |
| History | Actions performed via the panel and Telegram, changes in config files (including manual ones, with diffs) |

## What "Status" checks

- systemd services: telemt, telemt-panel, ocserv, caddy, haproxy (the list is configurable) — running state, errors in journals over the last 5 minutes;
- the Telemt config: TOML validity, WEB profiles matching users;
- ocserv: config, certificate validity (a warning 14 days ahead);
- disk usage, reachability of the Telegram servers (DC1–DC5), the HTTPS domains from settings;
- Telemt-Panel: loopback-only listening, HTTP response, telemt API availability;
- the signal from the agent on the RF server.

For common problems the panel offers one-click fixes: restart a service, vacuum the journal, edit a firewall rule — with confirmation and a record in "History".

## Panels managed by Helper

During installation `helper.sh` checks both panels:

- **Telemt-Panel** missing — it offers to install from [amirotin/telemt_panel](https://github.com/amirotin/telemt_panel), showing the list of releases to pick from. Mode: via Helper (unattended, on `127.0.0.1:8080`) or standalone (external port, own login).
- **WEB-oc-Panel** missing — it offers to install from [Grafdetorro/web-ocserv-panel](https://github.com/Grafdetorro/web-ocserv-panel). An installed ocserv (`occtl`) is required; without it the panel is skipped with a warning. The mode is asked by that panel's own installer.
- A panel **already installed** — it asks whether to integrate it into Helper. The default is yes.

Integration (the former standalone `unify.sh`, now part of `helper.sh`): the panel is moved to `127.0.0.1`, its own password login is disabled, Helper proxies it under the `/telemt/` and `/ocserv/` paths — accessible only with a Helper session. The panels' ports can be closed: only the Helper port stays open.

The Telemt core (the proxy server itself) is not installed by Helper — set it up separately from [telemt/telemt](https://github.com/telemt/telemt). The panel works without it but keeps warning.

## Requirements

- Debian or Ubuntu with systemd (the script installs dependencies via `apt`)
- Python 3.11 or newer
- root privileges
- The panel port open (default 4000); for Let's Encrypt also a free port 80

The script installs `openssl`, `sudo` and `certbot` itself if missing.

## Installation

```bash
git clone --branch v1.0.0-h-beta.1 --depth 1 https://github.com/Grafdetorro/helper.git
cd helper
sudo bash helper.sh
```

Or as a one-liner (review the script before piping it):

```bash
curl -fsSL https://raw.githubusercontent.com/Grafdetorro/helper/v1.0.0-h-beta.1/helper.sh | sudo bash
```

The script asks for:

1. **Panel domain** — Enter = no domain, login by IP (self-signed certificate).
2. **Panel port** — default 4000.
3. **Panel password** — 8+ characters, set once at installation.
4. **Panels** — install Telemt-Panel / WEB-oc-Panel (see above); for installed ones — whether to integrate.

At the end the script verifies the result itself: whether the panels listen on loopback and answer over HTTP.

### Unattended installation

| Variable | Effect |
| --- | --- |
| `HELPER_INSTALL_DOMAIN` | panel domain; empty = no domain |
| `HELPER_INSTALL_PORT` | panel port (default 4000) |
| `HELPER_USER` | system user of the panel (default `helper`) |
| `HELPER_PASSWORD` | panel password (8+ characters; asked otherwise) |
| `HELPER_TP_INSTALL=1` | install Telemt-Panel if missing |
| `HELPER_TP_MODE` | Telemt-Panel mode: `helper` or `standalone` |
| `HELPER_TP_VERSION` | Telemt-Panel version: a tag (e.g. `v0.6.2`) or `latest` |
| `HELPER_INTEGRATE_TP=0/1` | integrate an already installed Telemt-Panel |
| `HELPER_OCWEB_INSTALL=1` | install WEB-oc-Panel if missing |
| `HELPER_INTEGRATE_OCWEB=0/1` | integrate an already installed WEB-oc-Panel |

Example: `sudo HELPER_TP_INSTALL=1 HELPER_TP_MODE=helper bash helper.sh`. Values `1/yes/да` and `0/no/нет` are interchangeable. Without a terminal the script takes the defaults (panel-install questions default to "no", integration ones to "yes").

## Updating

Re-run `sudo bash helper.sh` over an installed version: configuration, password and certificate are preserved, services restart, and the questions about installed panels are asked again.

## Security

- The panel runs as the system user `helper` without login rights; files live in `/opt/helper` (code) and `/var/lib/helper` (data, user-accessible only).
- Every privileged action goes through the single command `/usr/local/sbin/helper-root` (passwordless sudo is granted for it alone). What it allows is a fixed list: reading journals and configs, restarting services, certificate management, firewall rules, known fixes. Everything done is written to "History".
- Login: the password is stored as a PBKDF2-SHA256 hash (300,000 iterations, salt); 5 failed attempts from one IP cause a one-minute pause (attempts are logged for fail2ban). A session lasts 12 hours, the cookie is `HttpOnly; Secure; SameSite=Strict`, every POST requires a CSRF token.
- Embedded panels are served only with a Helper session: one port exposed, one login.
- Before sending an error to the AI, the text is masked (tokens, emails, IPs, logins, passwords in configs) and shown to you for review — the panel itself changes nothing based on AI answers.

## Telegram bot and AI agent

Configured in "Settings": server name, bot token, your chat_id. The bot accepts messages from your private chat only.

- Notifications about problems found and resolved.
- Commands: `/status` — summary and RF availability; `/restart_telemt`, `/restart_panel`, `/restart_ocserv`, `/restart_ocweb`, `/restart_caddy`, `/restart_haproxy`; `/restart name`; `/help`.
- Any other text goes to the AI agent: it answers and proposes commands. Root commands run only after your confirmation — the bot sends a code, you reply `/yes_CODE`.

The AI works through an OpenAI-compatible API: URL, key and model are set in "Settings" (empty URL disables it). Without an AI the panel works as usual: error analysis comes from the built-in knowledge base.

## Server in Russia

If the main server is reachable from Russia via a proxy, run an agent on the RF server: the line for `/etc/cron.d` is shown in "Settings". Every 5 minutes the agent checks the proxy and "pings" Helper at a secret URL — Helper shows "RF access: ok/no, last signal at…".

## FAQ

**Forgot the panel password.** `sudo runuser -u helper -- python3 /opt/helper/helper.py --passwd` (substitute your `HELPER_USER` if changed).

**`HTTP 000` for telemt-panel in the post-install check.** The panel takes a moment to start; wait a few seconds and retry, or check `systemctl status telemt-panel`. `HTTP 401` for W-oc-P — the panel's own password login is still enabled (see its documentation).

**Which ports to close at the hoster.** Only the Helper port (default 4000) needs to be exposed, plus port 80 for Let's Encrypt. Ports 8080 and 3000 are loopback-only and can be closed.

**Own certificate.** "Settings" → certificate: Let's Encrypt (port 80, auto-renewal), your own PEM file (Helper copies it and watches for updates), or self-signed. One certificate covers Helper and the embedded panels; it can also be applied to ocserv (with a config backup).

## License

[GPL-3.0-or-later](LICENSE) © Grafdetorro.
