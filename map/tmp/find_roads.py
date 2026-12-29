"""ВРЕМЕННО: где прибавилось дорог (масштаб 14). find_roads.py live new out.json"""
import json, math, sqlite3, sys, zlib
from collections import Counter
from multiprocessing import Pool
sys.path.insert(0, "map")
from check_tiles import varint

ROADS = {"motorway", "trunk", "primary", "secondary", "tertiary", "minor", "service", "track", "motorway_construction", "primary_construction", "secondary_construction", "minor_construction", "tertiary_construction", "trunk_construction"}

def fields(data):
    pos = 0
    while pos < len(data):
        key, pos = varint(data, pos)
        if key & 7 == 0:
            value, pos = varint(data, pos)
        elif key & 7 == 2:
            n, pos = varint(data, pos); value = data[pos:pos + n]; pos += n
        elif key & 7 == 5:
            value = data[pos:pos + 4]; pos += 4
        else:
            value = data[pos:pos + 8]; pos += 8
        yield key >> 3, value

def ints(data):
    pos, out = 0, []
    while pos < len(data):
        v, pos = varint(data, pos); out.append(v)
    return out

def length(geometry):
    g, i, x, y, total = ints(geometry), 0, 0, 0, 0.0
    while i < len(g):
        cmd, n = g[i] & 7, g[i] >> 3; i += 1
        if cmd == 7: continue
        for _ in range(n):
            dx, dy = (g[i] >> 1) ^ -(g[i] & 1), (g[i + 1] >> 1) ^ -(g[i + 1] & 1); i += 2
            x += dx; y += dy
            if cmd == 2: total += math.hypot(dx, dy)
    return total

def roads(blob):
    """Метры дорог тайла по классам."""
    out, z, x, y = Counter(), 14, 0, 0
    for number, layer in fields(zlib.decompress(blob, 47)):
        if number != 3: continue
        parts = list(fields(layer))
        if next(v for n, v in parts if n == 1) != b"transportation": continue
        keys = [v.decode() for n, v in parts if n == 3]
        values = []
        for n, v in parts:
            if n == 4: values.append(next(iter(fields(v)))[1])
        extent = next((v for n, v in parts if n == 5), 4096)
        for n, f in parts:
            if n != 2: continue
            f = dict(fields(f))
            if f.get(3) != 2: continue
            t = ints(f.get(2, b""))
            tags = {keys[a]: values[b] for a, b in zip(t[::2], t[1::2])}
            out[tags.get("class", b"?").decode()] += length(f[4]) / extent
    return out

def pair(row):
    x, ty, a, b = row
    if a == b: return None
    return x, (1 << 14) - 1 - ty, (roads(a) if a else {}), (roads(b) if b else {})

if __name__ == "__main__":
    live, new, out = sys.argv[1:]
    db = sqlite3.connect(live, check_same_thread=False); db.execute("attach ? as n", (new,))
    db.execute("create index if not exists n.t on tiles(zoom_level,tile_column,tile_row)") if False else None
    sql = ("select b.tile_column,b.tile_row,a.tile_data,b.tile_data from n.tiles b left join main.tiles a on a.zoom_level=14 and "
           "a.tile_column=b.tile_column and a.tile_row=b.tile_row where b.zoom_level=14")
    before, after, gain, lost, one = Counter(), Counter(), Counter(), Counter(), {}
    changed = 0
    with Pool() as pool:
        for r in pool.imap_unordered(pair, db.execute(sql), 500):
            if not r: continue
            changed += 1
            x, y, a, b = r
            lat = math.atan(math.sinh(math.pi * (1 - 2 * (y + .5) / 16384)))
            m = 40075016.7 / 16384 * math.cos(lat)
            for k, v in a.items(): before[k] += v * m / 1000
            for k, v in b.items(): after[k] += v * m / 1000
            d = m * sum((b.get(k, 0) - a.get(k, 0)) for k in ROADS)
            if d > 2500: one[x, y] = (d, m * sum(a.get(k, 0) for k in ROADS))
            (gain if d > 0 else lost)[(x // 4, y // 4)] += abs(d)
    print("Изменившиеся тайлы z14:", changed)
    print("| Класс | км было | км стало |\n|---|---|---|")
    for k in sorted(set(before) | set(after)): print(f"| {k} | {before[k]:.0f} | {after[k]:.0f} |")
    net = Counter({k: gain[k] - lost[k] for k in gain})
    spots = []
    for (x, y), d in net.most_common(400):
        lon = (x + .5) / 4096 * 360 - 180; lat = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + .5) / 4096))))
        if all(math.hypot(lon - s["lon"], (lat - s["lat"]) * 1.4) > 0.6 for s in spots):
            spots.append({"lon": round(lon, 4), "lat": round(lat, 4), "km": round(d / 1000, 1)})
        if len(spots) == 25: break
    for s in spots: print("SPOT", s["lat"], s["lon"], s["km"], "км")
    print("Меньше всего стало:", [(round((x + .5) / 4096 * 360 - 180, 3), round(math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + .5) / 4096)))), 3), round(d / 1000, 1)) for (x, y), d in Counter({k: lost[k] - gain[k] for k in lost}).most_common(6)])
    spots = []
    for (x, y), (d, was) in sorted(one.items(), key=lambda i: -i[1][0] * (1 if i[1][1] > 3000 else 0.5)):
        lon = (x + .5) / 16384 * 360 - 180; lat = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + .5) / 16384))))
        if all(math.hypot(lon - s["lon"], (lat - s["lat"]) * 1.4) > 0.3 for s in spots):
            spots.append({"lon": round(lon, 5), "lat": round(lat, 5)}); print("ONE", round(lat, 5), round(lon, 5), "было", round(was / 1000, 1), "прибавилось", round(d / 1000, 1))
        if len(spots) == 8: break
    json.dump(spots, open(out, "w"))
