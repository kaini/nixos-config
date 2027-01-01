"""Publish the router's public IPv4 address for the WireGuard endpoint."""

import http.client
import ipaddress
import json
import os
from pathlib import Path
import subprocess
import sys
import time

record = "/v5/livedns/domains/pushrax.com/records/vpn"
token = os.environ.pop("GANDIV5_PERSONAL_ACCESS_TOKEN")
stamp = Path(os.environ["STATE_DIRECTORY"]) / "address"
links = json.loads(subprocess.check_output(
    ["ip", "-j", "-4", "addr", "show", "dev", sys.argv[1], "scope", "global"]
))
addresses = [
    addr["local"] for link in links for addr in link["addr_info"]
    if ipaddress.IPv4Address(addr["local"]).is_global
]
if len(addresses) != 1:
    sys.exit("Expected one public WAN IPv4 address, leaving DNS unchanged")
address = addresses[0]

# Check the interface frequently, but only contact Gandi on changes or hourly.
if stamp.exists() and stamp.read_text() == address:
    if 0 <= time.time() - stamp.stat().st_mtime < 3600:
        sys.exit(0)


def request(method, path, data=None):
    connection = http.client.HTTPSConnection("api.gandi.net", timeout=10)
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
    connection.request(method, path, json.dumps(data) if data else None, headers)
    response = connection.getresponse()
    body = response.read()
    connection.close()
    if not 200 <= response.status < 300:
        sys.exit(f"Gandi LiveDNS {method} failed with HTTP {response.status}")
    return body


desired = {"rrset_values": [address], "rrset_ttl": 300}
records = json.loads(request("GET", record))
current = next((r for r in records if r["rrset_type"] == "A"), {})
if any(current.get(key) != value for key, value in desired.items()):
    request("PUT", record + "/A", desired)
    print(f"Updated vpn.pushrax.com to {address} with TTL 300")
stamp.write_text(address)
