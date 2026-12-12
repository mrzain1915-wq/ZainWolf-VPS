# ★ ZainWolf VPS Panel ★

**SSH + Python Proxy + V2Ray + Trojan + SlowDNS — all-in-one VPS autoscript**

One script turns a fresh Ubuntu/Debian VPS into a complete tunneling server
with a professional account panel. Built and tested end-to-end with real
injector payloads (DarkTunnel / HTTP Injector style).

![Protocols](https://img.shields.io/badge/SSH-Working-brightgreen)
![Python Proxy](https://img.shields.io/badge/Python%20Proxy-Working-brightgreen)
![V2Ray](https://img.shields.io/badge/V2Ray%20VMess%2FVLESS-Working-brightgreen)
![Trojan](https://img.shields.io/badge/Trojan-Working-brightgreen)
![SlowDNS](https://img.shields.io/badge/SlowDNS-Working-brightgreen)
![Protected](https://img.shields.io/badge/Protected%20Build-Encrypted-gold)

---

<div align="center">

### 📢 Join Our Telegram Channel for Support & Updates

[![Telegram](https://img.shields.io/badge/Join-@wolfesim-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/wolfesim)

**https://t.me/wolfesim**

</div>

---

## ✨ Features

| Protocol | Port | Status |
|----------|------|--------|
| SSH (OpenSSH) | 22 | ✅ Working |
| SSH (Dropbear) | 109, 143 | ✅ Working |
| **Python Proxy** (payload + CONNECT) | 80, 8080 | ✅ Working |
| SSH WebSocket | 80 | ✅ Working |
| SSH WSS (TLS via Cloudflare) | 443 | ✅ Working |
| V2Ray VMess WS TLS | 443 `/vmess` | ✅ Working |
| V2Ray VLESS WS TLS | 443 `/vless` | ✅ Working |
| Trojan WS TLS | 443 `/trojan` | ✅ Working |
| SlowDNS (dnstt) | 53 UDP | ✅ Working |

- 🎛️ **Professional panel** — type `menu` for a color UI with live protocol status (● WORKING / ● STOPPED)
- 👥 Create SSH / VMess / VLESS / Trojan accounts with expiry dates
- 🔐 Protected encrypted build — installation token required (single-use)
- 📢 SSH connect banner with Telegram channel, shown to every user
- 🐌 SlowDNS tunnel over DNS (UDP 53) with per-server key
- 🔗 Ready-to-share account details: target, proxy, payload, import links
- 📊 **Live protocol status** — install finish screen and panel both show which protocols are WORKING
- 🔒 Python proxy targets are restricted to local SSH ports — it can never be abused as an open proxy
- 🚫 No license check, no IP lock, no backdoor — clean code you can read

## 📋 Requirements

- VPS with root access — Ubuntu 20.04 / 22.04 / 24.04 or Debian 11 / 12
- A domain on Cloudflare (free plan is fine)

## ☁️ Cloudflare Setup (do this first)

1. **DNS** → Add record → Type **A**, Name `ssh` (or any subdomain),
   IPv4 = your VPS IP, **Proxy ON** (orange cloud)
2. **SSL/TLS** → mode **Full**

## 🚀 Installation

```bash
wget -O install.sh https://raw.githubusercontent.com/mrzain1915-wq/ZainWolf-VPS/main/install.sh && chmod +x install.sh && ./install.sh
```

The script asks for your domain (example: `ssh.yourdomain.com`), installs
everything, runs a login self-test, and prints your default
VMess / VLESS / Trojan links plus a protocol status table.

## 🎛️ Panel

```bash
menu
```

```
==================================================
        Z A I N W O L F   V P S   P A N E L
     SSH  |  Python Proxy  |  V2Ray  |  Trojan  |  SlowDNS
==================================================

  Domain    : ssh.yourdomain.com
  Server IP : 1.2.3.4

--------------------------------------------------
  PROTOCOL STATUS
--------------------------------------------------
  [ WORKING ]  SSH (OpenSSH)           Port 22
  [ WORKING ]  Dropbear                Port 109/143
  [ WORKING ]  Python Proxy            Port 80
  [ WORKING ]  Python Proxy            Port 8080
  [ WORKING ]  VMess / VLESS / Trojan  Port 443
  [ WORKING ]  SlowDNS                 Port 53 (UDP)
--------------------------------------------------

--------------------------------------------------
  MENU
--------------------------------------------------
   1.  Create SSH Account
   2.  Create VMess Account
   3.  Create VLESS Account
   4.  Create Trojan Account
   5.  List All Accounts
   6.  Delete SSH Account
   7.  Restart All Services
   0.  Exit
==================================================
  Enter your choice:
```

## 📱 Client Setup (DarkTunnel / HTTP Injector)

**Direct mode (no proxy needed):**
- Target: `ssh.yourdomain.com:80@username:password`
- Payload:
  ```
  GET / HTTP/1.1[crlf]Host: ssh.yourdomain.com[crlf]Upgrade: websocket[crlf][crlf]
  ```

**HTTP Proxy mode:**
- Proxy: `YOUR_VPS_IP:8080`
- Target: `ssh.yourdomain.com:80@username:password`
- Payload: your injector payload (HEAD/GET + CONNECT supported)

The Python proxy handles payload, split payload, and CONNECT styles —
including payloads with extra junk headers after CONNECT.

## 🔧 How It Works

```
Client ──payload──▶ Python Proxy (80/8080) ──▶ Dropbear (109) ──▶ Internet
Client ──TLS/WS───▶ Cloudflare ──▶ Nginx (443) ──▶ Xray (VMess/VLESS/Trojan)
```

## 📄 License

Free to use and modify. Made with ❤️ by **Mr. Zain (ZainWolf)**.

---

## 🐌 SlowDNS Setup

SlowDNS tunnels SSH through DNS queries (UDP port 53) — useful where normal ports are blocked. After installation, create these two DNS records in Cloudflare:

| Type | Name | Target | Proxy |
|------|------|--------|-------|
| NS | `dns` | `ns.yourdomain.com` | — |
| A | `ns` | your VPS IP | **OFF (grey cloud)** |

The panel shows the SlowDNS host (`dns.yourdomain.com`) and public key with every SSH account. Clients enter host + key in their SlowDNS app.

> 🔐 Installation requires a single-use token. Get yours from our Telegram channel.
