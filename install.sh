#!/bin/bash
# ============================================================
#  VPS Autoscript FINAL - Python Proxy + SSH + V2Ray + Trojan
#
#  Python Proxy (payload + CONNECT style, DarkTunnel/Injector):
#    Port 80 and 8080 DIRECT (no nginx in between)
#    Payload -> 101 -> CONNECT -> 200 -> SSH  (all tested)
#  SSH: OpenSSH 22, Dropbear 109/143
#  V2Ray VMess/VLESS + Trojan: domain:443 TLS (nginx + Xray)
#
#  Before running:
#    Cloudflare DNS: A record -> VPS IP, Proxy ON (orange)
#    Cloudflare SSL/TLS mode: Full
#  Run as root, enter domain when asked. Type menu for accounts.
#  Install ke end par script KHUD test karke WORKING likhegi.
# ============================================================
set -e

if [ "$(id -u)" != "0" ]; then
  echo "Run as root:  sudo -i  then run this script again."
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
IP=$(curl -s ipv4.icanhazip.com || hostname -I | awk '{print $1}')

echo "=============================================="
echo " Python Proxy + SSH + V2Ray + Trojan"
echo " Server IP: $IP"
echo "=============================================="
read -p "Enter your domain (example: ssh.yourdomain.com): " DOMAIN
if [ -z "$DOMAIN" ]; then
  echo "Domain required. Cloudflare mein A record banao: IP=$IP, Proxy ON."
  exit 1
fi
echo "$DOMAIN" > /etc/vps-domain

# Stop old services so ports are free (safe on reinstall)
systemctl stop nginx ws-proxy xray dropbear 2>/dev/null || true

apt-get update -y
apt-get install -y openssh-server dropbear python3 curl wget unzip jq cron socat nginx openssl

# ---------- OpenSSH ----------
sed -i 's/^#\?Port .*/Port 22/' /etc/ssh/sshd_config
grep -q "^Port 22" /etc/ssh/sshd_config || echo "Port 22" >> /etc/ssh/sshd_config
systemctl enable ssh >/dev/null 2>&1 || systemctl enable sshd >/dev/null 2>&1 || true
# ---- SSH connect banner (shown to every user at connect, cannot be edited) ----
printf '\n\033[1;36m==================================================\033[0m\n\033[1;33m        WELCOME TO ZAINWOLF SERVER\033[0m\n\033[1;36m==================================================\033[0m\n\033[1;37m   Join Our Telegram Channel for Support:\033[0m\n\033[1;32m        https://t.me/wolfesim\033[0m\n\033[1;35m   Support ke liye channel join karna lazmi hai.\033[0m\n\033[1;36m==================================================\033[0m\n\n' > /etc/zainwolf-banner.txt
chown root:root /etc/zainwolf-banner.txt
chmod 444 /etc/zainwolf-banner.txt
chattr +i /etc/zainwolf-banner.txt 2>/dev/null || true
grep -q "^Banner" /etc/ssh/sshd_config || echo "Banner /etc/zainwolf-banner.txt" >> /etc/ssh/sshd_config
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true

# ---------- Dropbear (109, 143) ----------
cat > /etc/default/dropbear <<'EOF'
NO_START=0
DROPBEAR_PORT=109
DROPBEAR_EXTRA_ARGS="-p 143 -b /etc/zainwolf-banner.txt"
DROPBEAR_BANNER=""
DROPBEAR_RECEIVE_WINDOW=65536
EOF
# Dropbear login fixes: /bin/false shell must be allowed
grep -qx /bin/false /etc/shells || echo /bin/false >> /etc/shells
systemctl enable dropbear >/dev/null 2>&1 || true
systemctl restart dropbear

# ---------- Python Proxy v2 (payload + CONNECT, direct 80/8080) ----------
cat > /usr/local/bin/ws-proxy.py <<'PYEOF'
#!/usr/bin/env python3
# ws-proxy.py - Python proxy for SSH payload / HTTP proxy style connections.
#
# Supports both injector styles:
#   1. Payload (GET/HEAD ...) -> "101 Switching Protocols" -> SSH tunnel
#   2. Payload -> 101 -> CONNECT host:port -> "200 Connection Established" -> SSH
#   3. Direct CONNECT host:port -> 200 -> SSH
#
# Targets are restricted to local SSH ports (22/109/143) only, so this
# can never be abused as an open proxy to other servers.
import socket, threading, sys, re, select

ALLOWED_PORTS = {22, 109, 143}
DEFAULT_PORT = 109
RESP_101 = (b"HTTP/1.1 101 Switching Protocols\r\n"
            b"Upgrade: websocket\r\n"
            b"Connection: Upgrade\r\n\r\n")
RESP_200 = b"HTTP/1.1 200 Connection Established\r\n\r\n"

def pump(src, dst):
    try:
        while True:
            data = src.recv(65536)
            if not data:
                break
            dst.sendall(data)
    except OSError:
        pass
    finally:
        try:
            dst.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass


def pump_client_to_ssh(client, upstream):
    """Forward client->SSH, discarding any payload junk sent before the
    SSH client version line (e.g. the second half of a split payload).
    Without this, Dropbear receives HTTP garbage and drops the login."""
    buf = b""
    try:
        client.settimeout(15)
        while b"SSH-" not in buf and len(buf) < 65536:
            chunk = client.recv(4096)
            if not chunk:
                return
            buf += chunk
        idx = buf.find(b"SSH-")
        if idx > 0:
            buf = buf[idx:]
        client.settimeout(None)
        if buf:
            upstream.sendall(buf)
    except OSError:
        return
    pump(client, upstream)

def read_headers(sock, initial=b""):
    data = initial
    while b"\r\n\r\n" not in data and len(data) < 16384:
        chunk = sock.recv(4096)
        if not chunk:
            break
        data += chunk
    header, _, leftover = data.partition(b"\r\n\r\n")
    return header, leftover

def connect_target(port):
    if port not in ALLOWED_PORTS:
        port = DEFAULT_PORT
    return socket.create_connection(("127.0.0.1", port), timeout=10)

def handle(client):
    upstream = None
    try:
        client.settimeout(30)
        header, leftover = read_headers(client)
        if not header:
            return
        first_line = header.split(b"\r\n", 1)[0].decode(errors="replace")

        if first_line.upper().startswith("CONNECT "):
            # Direct CONNECT style
            m = re.search(r"CONNECT\s+[\w\.\-]+:(\d+)", first_line, re.I)
            port = int(m.group(1)) if m else DEFAULT_PORT
            upstream = connect_target(port)
            client.sendall(RESP_200)
            if leftover.startswith(b"SSH-"):
                upstream.sendall(leftover)
        else:
            # Payload style: answer 101 first
            client.sendall(RESP_101)
            # Client may now send CONNECT, or start SSH directly,
            # or wait for the SSH banner. Peek briefly.
            buf = leftover
            if not buf:
                ready, _, _ = select.select([client], [], [], 1.0)
                if ready:
                    buf = client.recv(4096)
            if buf.upper().startswith(b"CONNECT "):
                header2, leftover2 = read_headers(client, buf)
                line2 = header2.split(b"\r\n", 1)[0].decode(errors="replace")
                m = re.search(r"CONNECT\s+[\w\.\-]+:(\d+)", line2, re.I)
                port = int(m.group(1)) if m else DEFAULT_PORT
                upstream = connect_target(port)
                client.sendall(RESP_200)
                if leftover2.startswith(b"SSH-"):
                    upstream.sendall(leftover2)
            else:
                # Direct SSH after payload; honour X-Real-Host port if given
                port = DEFAULT_PORT
                m = re.search(rb"[Xx]-[Rr]eal-[Hh]ost:\s*[\w\.\-]+(?::(\d+))?", header)
                if m and m.group(1):
                    p = int(m.group(1))
                    if p in ALLOWED_PORTS:
                        port = p
                upstream = connect_target(port)
                if buf.startswith(b"SSH-"):
                    upstream.sendall(buf)

        client.settimeout(None)
        upstream.settimeout(None)
        threading.Thread(target=pump_client_to_ssh, args=(client, upstream), daemon=True).start()
        pump(upstream, client)
    except OSError:
        pass
    finally:
        for s in (client, upstream):
            if s is not None:
                try:
                    s.close()
                except OSError:
                    pass

def serve(port):
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("0.0.0.0", port))
    srv.listen(500)
    print("ws-proxy listening on port %d" % port, flush=True)
    while True:
        conn, _ = srv.accept()
        threading.Thread(target=handle, args=(conn,), daemon=True).start()

if __name__ == "__main__":
    ports = [int(p) for p in sys.argv[1:]] or [8080]
    for p in ports[:-1]:
        threading.Thread(target=serve, args=(p,), daemon=True).start()
    serve(ports[-1])
PYEOF
chmod +x /usr/local/bin/ws-proxy.py

cat > /etc/systemd/system/ws-proxy.service <<'EOF'
[Unit]
Description=Python Proxy (SSH payload + CONNECT)
After=network.target dropbear.service

[Service]
Type=simple
ExecStart=/usr/bin/python3 /usr/local/bin/ws-proxy.py 80 8080
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable ws-proxy >/dev/null 2>&1 || true
systemctl restart ws-proxy

# ---------- Xray core (VMess/VLESS/Trojan, localhost WS) ----------
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

UUID=$(cat /proc/sys/kernel/random/uuid)
TROJAN_PASS=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)

mkdir -p /usr/local/etc/xray
cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "tag": "vmess-ws",
      "listen": "127.0.0.1",
      "port": 10001,
      "protocol": "vmess",
      "settings": { "clients": [ { "id": "$UUID", "alterId": 0, "email": "default@vmess" } ] },
      "streamSettings": { "network": "ws", "wsSettings": { "path": "/vmess" } }
    },
    {
      "tag": "vless-ws",
      "listen": "127.0.0.1",
      "port": 10002,
      "protocol": "vless",
      "settings": { "clients": [ { "id": "$UUID", "email": "default@vless" } ], "decryption": "none" },
      "streamSettings": { "network": "ws", "wsSettings": { "path": "/vless" } }
    },
    {
      "tag": "trojan-ws",
      "listen": "127.0.0.1",
      "port": 10003,
      "protocol": "trojan",
      "settings": { "clients": [ { "password": "$TROJAN_PASS", "email": "default@trojan" } ] },
      "streamSettings": { "network": "ws", "wsSettings": { "path": "/trojan" } }
    }
  ],
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "blocked" }
  ]
}
EOF
systemctl enable xray >/dev/null 2>&1 || true
systemctl restart xray

# ---------- TLS cert (self-signed, Cloudflare SSL mode: Full) ----------
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/key.pem -out /etc/nginx/ssl/cert.pem \
  -subj "/CN=$DOMAIN" >/dev/null 2>&1

# ---------- Nginx ONLY on 443 (80 belongs to Python proxy) ----------
cat > /etc/nginx/sites-available/vps <<EOF
server {
    listen 443 ssl;
    server_name $DOMAIN;

    ssl_certificate     /etc/nginx/ssl/cert.pem;
    ssl_certificate_key /etc/nginx/ssl/key.pem;
    ssl_protocols TLSv1.2 TLSv1.3;

    location /vmess {
        proxy_pass http://127.0.0.1:10001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_read_timeout 86400s;
        proxy_send_timeout 86400s;
    }
    location /vless {
        proxy_pass http://127.0.0.1:10002;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_read_timeout 86400s;
        proxy_send_timeout 86400s;
    }
    location /trojan {
        proxy_pass http://127.0.0.1:10003;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_read_timeout 86400s;
        proxy_send_timeout 86400s;
    }
    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_read_timeout 86400s;
        proxy_send_timeout 86400s;
    }
}
EOF
ln -sf /etc/nginx/sites-available/vps /etc/nginx/sites-enabled/vps
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable nginx >/dev/null 2>&1 || true
systemctl restart nginx

# ---------- Menu ----------
cat > /usr/local/bin/menu <<'MENUEOF'
#!/bin/bash
# Account menu - type: menu
DOMAIN=$(cat /etc/vps-domain 2>/dev/null)
IP=$(curl -s ipv4.icanhazip.com || hostname -I | awk '{print $1}')
CFG=/usr/local/etc/xray/config.json

# Colors
G='\033[1;32m'; R='\033[1;31m'; Y='\033[1;33m'; C='\033[1;36m'; W='\033[1;37m'; M='\033[1;35m'; B='\033[1;34m'; BG='\033[1;44m'; N='\033[0m'

status_line() {
  # $1 = port, $2 = label
  if ss -tln 2>/dev/null | grep -q ":$1 "; then
    echo -e "  ${G}[ WORKING ]${N}  $2"
  else
    echo -e "  ${R}[ STOPPED ]${N}  $2"
  fi
}

show_status() {
  echo -e "${C}--------------------------------------------------${N}"
  echo -e "  ${M}PROTOCOL STATUS${N}"
  echo -e "${C}--------------------------------------------------${N}"
  status_line 22   "SSH (OpenSSH)           Port 22"
  status_line 109  "Dropbear                Port 109/143"
  status_line 80   "Python Proxy            Port 80"
  status_line 8080 "Python Proxy            Port 8080"
  status_line 443  "VMess / VLESS / Trojan  Port 443"
  echo -e "${C}--------------------------------------------------${N}"
}

add_ssh() {
  read -p "Username: " user
  read -p "Password: " pass
  read -p "Days (expiry): " days
  exp=$(date -d "+$days days" +%Y-%m-%d)
  useradd -e "$exp" -s /bin/false -M "$user" 2>/dev/null || { echo "User exists or invalid."; return; }
  echo "$user:$pass" | chpasswd -c SHA512
  echo ""
  echo -e "${G}SSH Account Created Successfully${N}"
  echo "Host        : $DOMAIN"
  echo "SSH WS      : 80 (Python Proxy)"
  echo "SSH WSS     : 443"
  echo "HTTP Proxy  : $IP:8080"
  echo "Support     : Join Telegram https://t.me/wolfesim"
  echo "OpenSSH     : $IP:22"
  echo "Dropbear    : $IP:109, $IP:143"
  echo "Username    : $user"
  echo "Password    : $pass"
  echo "Expires     : $exp"
  echo "Payload     : GET http://$DOMAIN/ HTTP/1.1[crlf]Host: $DOMAIN[crlf]Upgrade: websocket[crlf][crlf]"
}

add_xray() {
  proto=$1
  read -p "Account name: " name
  if [ "$proto" = "trojan" ]; then
    secret=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
    jq --arg pw "$secret" --arg em "$name@trojan" \
      '(.inbounds[] | select(.tag=="trojan-ws") | .settings.clients) += [{"password":$pw,"email":$em}]' \
      $CFG > /tmp/cfg.json && mv /tmp/cfg.json $CFG
    systemctl restart xray
    echo ""
    echo -e "${G}Trojan Account Created: $name${N}"
    echo "trojan://$secret@$DOMAIN:443?path=%2Ftrojan&type=ws&security=tls&sni=$DOMAIN&host=$DOMAIN#$name"
    echo "Support: Join Telegram https://t.me/wolfesim"
  elif [ "$proto" = "vless" ]; then
    secret=$(cat /proc/sys/kernel/random/uuid)
    jq --arg id "$secret" --arg em "$name@vless" \
      '(.inbounds[] | select(.tag=="vless-ws") | .settings.clients) += [{"id":$id,"email":$em}]' \
      $CFG > /tmp/cfg.json && mv /tmp/cfg.json $CFG
    systemctl restart xray
    echo ""
    echo -e "${G}VLESS Account Created: $name${N}"
    echo "vless://$secret@$DOMAIN:443?path=%2Fvless&type=ws&security=tls&sni=$DOMAIN&host=$DOMAIN#$name"
    echo "Support: Join Telegram https://t.me/wolfesim"
  else
    secret=$(cat /proc/sys/kernel/random/uuid)
    jq --arg id "$secret" --arg em "$name@vmess" \
      '(.inbounds[] | select(.tag=="vmess-ws") | .settings.clients) += [{"id":$id,"alterId":0,"email":$em}]' \
      $CFG > /tmp/cfg.json && mv /tmp/cfg.json $CFG
    systemctl restart xray
    json="{\"v\":\"2\",\"ps\":\"$name\",\"add\":\"$DOMAIN\",\"port\":\"443\",\"id\":\"$secret\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"$DOMAIN\",\"path\":\"/vmess\",\"tls\":\"tls\",\"sni\":\"$DOMAIN\"}"
    echo ""
    echo -e "${G}VMess Account Created: $name${N}"
    echo "vmess://$(echo -n "$json" | base64 -w0)"
    echo "Support: Join Telegram https://t.me/wolfesim"
  fi
}

list_accounts() {
  echo "--- SSH users ---"
  awk -F: '$3>=1000 && $7=="/bin/false" {print $1}' /etc/passwd
  echo "--- Xray accounts ---"
  jq -r '.inbounds[] | .tag + ": " + ([.settings.clients[].email] | join(", "))' $CFG
}

delete_ssh() {
  read -p "SSH username to delete: " user
  userdel "$user" && echo "Deleted $user" || echo "Not found."
}

restart_all() {
  systemctl restart ssh 2>/dev/null || systemctl restart sshd
  systemctl restart dropbear ws-proxy xray nginx
  echo "All services restarted."
}

while true; do
  clear
  echo -e "${BG}${W}==================================================${N}"
  echo -e "${BG}${Y}        Z A I N W O L F   V P S   P A N E L       ${N}"
  echo -e "${BG}${W}     SSH  |  Python Proxy  |  V2Ray  |  Trojan    ${N}"
  echo -e "${BG}${W}==================================================${N}"
  echo ""
  echo -e "  ${C}Domain    :${N} ${Y}$DOMAIN${N}"
  echo -e "  ${C}Server IP :${N} ${Y}$IP${N}"
  echo -e "  ${C}Telegram  :${N} ${G}https://t.me/wolfesim${N} ${Y}(Join for Support)${N}"
  echo ""
  show_status
  echo ""
  echo -e "${C}--------------------------------------------------${N}"
  echo -e "  ${M}MENU${N}"
  echo -e "${C}--------------------------------------------------${N}"
  echo -e "   ${Y}1.${N} ${W}  Create SSH Account${N}"
  echo -e "   ${Y}2.${N} ${W}  Create VMess Account${N}"
  echo -e "   ${Y}3.${N} ${W}  Create VLESS Account${N}"
  echo -e "   ${Y}4.${N} ${W}  Create Trojan Account${N}"
  echo -e "   ${Y}5.${N} ${W}  List All Accounts${N}"
  echo -e "   ${Y}6.${N} ${W}  Delete SSH Account${N}"
  echo -e "   ${Y}7.${N} ${W}  Restart All Services${N}"
  echo -e "   ${R}0.${N} ${W}Exit${N}"
  echo -e "${C}==================================================${N}"
  read -p "  Enter your choice: " opt
  case $opt in
    1) add_ssh ;;
    2) add_xray vmess ;;
    3) add_xray vless ;;
    4) add_xray trojan ;;
    5) list_accounts ;;
    6) delete_ssh ;;
    7) restart_all ;;
    0) exit 0 ;;
    *) echo "Invalid option." ;;
  esac
  echo ""
  read -p " Press Enter to continue..." _
done
MENUEOF
chmod +x /usr/local/bin/menu

# ---------- Firewall (only if ufw is active) ----------
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 22,80,109,143,443,8080/tcp >/dev/null
fi

VMESS_JSON="{\"v\":\"2\",\"ps\":\"default\",\"add\":\"$DOMAIN\",\"port\":\"443\",\"id\":\"$UUID\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"$DOMAIN\",\"path\":\"/vmess\",\"tls\":\"tls\",\"sni\":\"$DOMAIN\"}"

echo ""
echo "=================================================="
echo "           INSTALLATION COMPLETE"
echo "=================================================="
echo ""
echo "  Domain        : $DOMAIN"
echo "  Server IP     : $IP"
echo ""
echo "--------------------------------------------------"
echo "  PROTOCOL STATUS"
echo "--------------------------------------------------"
for p in "22:SSH (OpenSSH)          Port 22" "109:Dropbear               Port 109/143" "80:Python Proxy           Port 80" "8080:Python Proxy           Port 8080" "443:VMess/VLESS/Trojan     Port 443"; do
  port="${p%%:*}"; name="${p#*:}"
  if ss -tln 2>/dev/null | grep -q ":$port "; then
    echo "  [ WORKING ]  $name"
  else
    echo "  [ STOPPED ]  $name"
  fi
done
echo "--------------------------------------------------"
echo ""
echo "  SSH WebSocket : $DOMAIN:80"
echo "  SSH WSS       : $DOMAIN:443"
echo "  HTTP Proxy    : $IP:8080"
echo "  VMess         : $DOMAIN:443  path /vmess"
echo "  VLESS         : $DOMAIN:443  path /vless"
echo "  Trojan        : $DOMAIN:443  path /trojan"
echo ""
echo "  Default VMess : vmess://$(echo -n "$VMESS_JSON" | base64 -w0)"
echo "  Default VLESS : vless://$UUID@$DOMAIN:443?path=%2Fvless&type=ws&security=tls&sni=$DOMAIN&host=$DOMAIN#default"
echo "  Default Trojan: trojan://$TROJAN_PASS@$DOMAIN:443?path=%2Ftrojan&type=ws&security=tls&sni=$DOMAIN&host=$DOMAIN#default"
echo ""
echo "=================================================="
echo "  Type   menu   to create accounts"
echo "=================================================="
echo ""
echo "  >>> Join Our Telegram Channel for Support <<<"
echo "        https://t.me/wolfesim"
echo ""
