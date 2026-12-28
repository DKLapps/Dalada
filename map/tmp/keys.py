"""ВРЕМЕННО: сколько объектов и с какими полями в слоях, было и стало. keys.py live new"""
import sqlite3, sys, zlib
from collections import Counter
from multiprocessing import Pool
sys.path[:0] = ["map", "map/tmp"]
from find_roads import fields, ints
def stat(blob):
    out = Counter()
    for n, layer in fields(zlib.decompress(blob, 47)):
        if n != 3: continue
        parts = list(fields(layer)); name = next(v for k, v in parts if k == 1).decode()
        keys = [v.decode() for k, v in parts if k == 3]
        vals = [next(iter(fields(v)))[1] for k, v in parts if k == 4]
        for k, f in parts:
            if k != 2: continue
            out[name, ""] += 1
            t = ints(dict(fields(f)).get(2, b""))
            for a, b in zip(t[::2], t[1::2]):
                out[name, keys[a]] += 1
                if keys[a] in ("class", "brunnel"): out[name, f"{keys[a]}={vals[b].decode() if isinstance(vals[b], bytes) else vals[b]}"] += 1
    return out
def total(path, where):
    db = sqlite3.connect(path, check_same_thread=False); out = Counter()
    with Pool() as pool:
        for c in pool.imap_unordered(stat, (r[0] for r in db.execute("select tile_data from tiles where " + where)), 300): out.update(c)
    return out
if __name__ == "__main__":
    for title, where in (("z4-12", "zoom_level between 4 and 12"), ("z14, каждый третий столбец", "zoom_level=14 and tile_column % 3 = 0")):
        a, b = total(sys.argv[1], where), total(sys.argv[2], where)
        print("KEYS", title)
        for key in sorted(set(a) | set(b)):
            x, y = a[key], b[key]
            if key[1] == "" or (max(x, y) > 50 and abs(y - x) > 0.08 * max(x, y)) or key[1] in ("name", "name:ru", "name:kk", "name:en", "name_en", "name:latin"): print("KEY", key[0], key[1] or "(объектов)", x, y)
