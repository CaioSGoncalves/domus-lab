#!/usr/bin/env python3
"""flixctl — toggles the download stack via HTTP webhook (port 9191).

GET /flix/on   -> docker start radarr sonarr prowlarr bazarr qbittorrent
GET /flix/off  -> docker stop  radarr sonarr prowlarr bazarr qbittorrent
GET /stats     -> JSON with hdd-pool disk usage (used by the homepage widget)
"""
import json
import shutil
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer

STACK = ["radarr", "sonarr", "prowlarr", "bazarr", "qbittorrent"]


def manage(action):
    subprocess.run(["docker", "start" if action == "on" else "stop"] + STACK, check=False)
    return "stack " + action


def stats():
    # statvfs on the ZFS bind reports ~0 used; use du for the real usage.
    total = shutil.disk_usage("/data").total
    out = subprocess.run(["du", "-s", "-B1", "/data"], capture_output=True, text=True)
    used = int(out.stdout.split()[0]) if out.returncode == 0 else 0
    return {"disk": {"used": round(used / 1e9, 1), "total": round(total / 1e9, 1)}}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path in ("/flix/on", "/flix/off"):
            body = manage(self.path.split("/")[-1]).encode()
            self.send_response(200)
        elif self.path == "/stats":
            body = json.dumps(stats()).encode()
            self.send_response(200)
        else:
            body = b"not found"
            self.send_response(404)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 9191), Handler).serve_forever()