"""ВРЕМЕННО: рабочая карта по публичному адресу — дороги в селе Цабелевка и у Кызылорды."""
import json, math, sys, urllib.request
sys.path[:0] = ["map", "map/tmp"]
from find_roads import roads
from region_sizes import tile
base = json.load(open("map/config.json"))["public_base"]
for name, lat, lon in (("Цабелевка", 53.6902, 62.89673), ("Кызылорда", 44.8325, 65.46753)):
    x, y = tile(lon, lat, 14); m = 40075016.7 / 16384 * math.cos(math.radians(lat)) / 1000
    r = urllib.request.urlopen(urllib.request.Request(f"{base}/tiles/14/{x}/{y}.pbf", headers={"User-Agent": "curl/8", "Accept-Encoding": "gzip"}))
    print("LIVE", name, r.status, r.headers["Last-Modified"], r.headers["Content-Encoding"], {k: round(v * m, 1) for k, v in roads(r.read()).items()})
