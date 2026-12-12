#!/bin/bash
# ZainWolf Token Server Setup - run ONCE on owner's VPS (wolfesim.ggff.net)
set -e
mkdir -p /etc/zainwolf
touch /etc/zainwolf/tokens.txt
chmod 600 /etc/zainwolf/tokens.txt

cat > /usr/local/bin/zainwolf-token-server.py <<'PY'
#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs
import threading

TOKENS = "/etc/zainwolf/tokens.txt"
lock = threading.Lock()

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        u = urlparse(self.path)
        if u.path != "/verify-token":
            self.send_response(404); self.end_headers(); return
        token = parse_qs(u.query).get("token", [""])[0].strip()
        result = "INVALID"
        if token:
            with lock:
                try:
                    lines = [l.strip() for l in open(TOKENS) if l.strip()]
                except FileNotFoundError:
                    lines = []
                if token in lines:
                    lines.remove(token)  # single-use: burn after verify
                    with open(TOKENS, "w") as f:
                        f.write("\n".join(lines) + ("\n" if lines else ""))
                    result = "VALID"
        body = result.encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass

HTTPServer(("127.0.0.1", 8899), H).serve_forever()
PY

cat > /etc/systemd/system/zainwolf-token.service <<'UNIT'
[Unit]
Description=ZainWolf Token Server
After=network.target
[Service]
ExecStart=/usr/bin/python3 /usr/local/bin/zainwolf-token-server.py
Restart=always
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now zainwolf-token

# zw-token command: create / list / delete tokens
cat > /usr/local/bin/zw-token <<'CMD'
#!/bin/bash
TOKENS=/etc/zainwolf/tokens.txt
touch "$TOKENS"
case "$1" in
  create)
    T="ZW-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)"
    echo "$T" >> "$TOKENS"
    echo "New token: $T"
    echo "(Single-use. Share it with the buyer.)"
    ;;
  list)
    echo "Active tokens:"
    cat "$TOKENS"
    ;;
  delete)
    sed -i "/^$2$/d" "$TOKENS"
    echo "Deleted: $2"
    ;;
  *)
    echo "Usage: zw-token create | list | delete <token>"
    ;;
esac
CMD
chmod +x /usr/local/bin/zw-token

# nginx: add /verify-token location into existing ZainWolf server block
NGINX_CONF=$(grep -rl "server_name" /etc/nginx/sites-enabled/ /etc/nginx/conf.d/ 2>/dev/null | head -1)
if [ -n "$NGINX_CONF" ] && ! grep -q "verify-token" "$NGINX_CONF"; then
  python3 - "$NGINX_CONF" <<'PY'
import sys
p = sys.argv[1]
src = open(p).read()
loc = """
    location /verify-token {
        proxy_pass http://127.0.0.1:8899;
        proxy_set_header Host $host;
    }
"""
idx = src.rfind("}")
src = src[:idx] + loc + src[idx:]
open(p, "w").write(src)
print("nginx location added to", p)
PY
  nginx -t && systemctl reload nginx
fi

echo ""
echo "=================================================="
echo "  TOKEN SERVER READY"
echo "=================================================="
echo "  Create token : zw-token create"
echo "  List tokens  : zw-token list"
echo "  Delete token : zw-token delete ZW-XXXX-XXXX-XXXX"
echo "=================================================="
