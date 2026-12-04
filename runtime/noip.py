import base64
import ipaddress
import json
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen


def request(url, headers=None, method="GET"):
    with urlopen(Request(url, headers=headers or {}, method=method), timeout=10) as response:
        return response.read().decode().strip()


settings = json.loads(Path(".noip.json").read_text(encoding="utf-8"))
base = "http://169.254.169.254/latest"
token = request(
    f"{base}/api/token",
    {"X-aws-ec2-metadata-token-ttl-seconds": "60"},
    "PUT",
)
ip = str(ipaddress.IPv4Address(request(
    f"{base}/meta-data/public-ipv4",
    {"X-aws-ec2-metadata-token": token},
)))
state = Path(".noip-current")
current = f"{settings['hostname']} {ip}"
if state.exists() and state.read_text(encoding="utf-8").strip() == current:
    raise SystemExit(0)

credentials = f"{settings['username']}:{settings['password']}".encode()
query = urlencode({"hostname": settings["hostname"], "myip": ip})
result = request(
    f"https://dynupdate.no-ip.com/nic/update?{query}",
    {
        "Authorization": f"Basic {base64.b64encode(credentials).decode()}",
        "User-Agent": settings["user_agent"],
    },
)
status = result.split(maxsplit=1)[0] if result else ""
if status not in ("good", "nochg"):
    raise SystemExit("No-IP rechazó la actualización del hostname")
state.write_text(current + "\n", encoding="utf-8")
