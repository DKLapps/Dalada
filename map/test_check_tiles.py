#!/usr/bin/env python3
"""Проверка check_tiles.py и pack_mbtiles.py на маленьких картах: python3 map/test_check_tiles.py"""

import contextlib
import gzip
import io
import json
import sqlite3
import tempfile
import unittest
from pathlib import Path

import check_tiles
import dump_mbtiles
import pack_mbtiles
from region_sizes import MIN_ZOOM, PATTERN, REGIONS, tile

STYLE = json.loads((check_tiles.HERE / "style" / "liberty.json").read_text())
LAYERS = sorted({layer["source-layer"] for layer in STYLE["layers"] if "source-layer" in layer})


def number(value: int) -> bytes:
    out = b""
    while value > 0x7F:
        out += bytes([value & 0x7F | 0x80])
        value >>= 7
    return out + bytes([value])


def field(tag: int, body: bytes) -> bytes:
    return bytes([tag]) + number(len(body)) + body


def pbf(sizes: dict[str, int]) -> bytes:
    # Версия слоя (поле 15) стоит первой, как её пишут некоторые сборщики.
    return b"".join(field(0x1A, b"\x78\x02" + field(0x0A, n.encode()) + field(0x12, b"x" * s)) for n, s in sizes.items())


def full_map() -> dict[tuple, bytes]:
    """Все масштабы и по 20 тайлов на масштаб в каждом районе."""
    data = gzip.compress(pbf({name: 200 for name in LAYERS}), mtime=0)
    tiles = {(zoom, 0, 0): data for zoom in range(check_tiles.MAX_ZOOM + 1)}
    for region in (match.groupdict() for match in PATTERN.finditer(REGIONS.read_text())):
        for zoom in range(MIN_ZOOM, int(region["max"]) + 1):
            x0, y0 = tile(float(region["west"]), float(region["north"]), zoom)
            x1, y1 = tile(float(region["east"]), float(region["south"]), zoom)
            box = [(zoom, x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]
            tiles.update(dict.fromkeys(box[:20], data))
    return tiles


class CheckTiles(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name)
        self.tiles = full_map()
        self.live = self.save("live", self.tiles)

    def save(self, name: str, tiles: dict[tuple, bytes]) -> Path:
        path = self.folder / f"{name}.mbtiles"
        with contextlib.closing(sqlite3.connect(path)) as db:
            db.execute("create table tiles (zoom_level, tile_column, tile_row, tile_data blob)")
            rows = [(z, x, (1 << z) - 1 - y, data) for (z, x, y), data in tiles.items()]
            db.executemany("insert into tiles values (?, ?, ?, ?)", rows)
            db.commit()
        return path

    def run_check(self, tiles: dict[tuple, bytes]) -> tuple[bool, str]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            try:
                check_tiles.main(self.live, self.save("new", tiles))
            except SystemExit:
                return False, out.getvalue()
        return True, out.getvalue()

    def test_same_map_passes(self):
        passed, text = self.run_check(self.tiles)
        self.assertTrue(passed, text)
        self.assertIn("Новых тайлов 0, изменится 0, нет в новой карте 0", text)

    def test_empty_map_is_refused(self):
        self.assertFalse(self.run_check({})[0])

    def test_missing_zoom_is_refused(self):
        passed, text = self.run_check({key: data for key, data in self.tiles.items() if key[0] != 3})
        self.assertFalse(passed)
        self.assertIn("масштаб 3: в новой карте пусто", text)

    def test_lost_region_is_refused(self):
        region = next(m.groupdict() for m in PATTERN.finditer(REGIONS.read_text()) if m["id"] == "petropavl")
        x0, y0 = tile(float(region["west"]), float(region["north"]), 14)
        x1, y1 = tile(float(region["east"]), float(region["south"]), 14)
        lost = {k: d for k, d in self.tiles.items() if not (k[0] == 14 and x0 <= k[1] <= x1 and y0 <= k[2] <= y1)}
        passed, text = self.run_check(lost)
        self.assertFalse(passed)
        self.assertIn("район petropavl: тайлов", text)

    def test_lost_roads_are_refused(self):
        data = gzip.compress(pbf({name: 200 for name in LAYERS if name != "transportation"}), mtime=0)
        passed, text = self.run_check(dict.fromkeys(self.tiles, data))
        self.assertFalse(passed)
        self.assertIn("слой transportation: в новой карте пусто", text)

    def test_pack_restores_the_same_tiles(self):
        with contextlib.redirect_stdout(io.StringIO()):
            dump_mbtiles.main(self.live, self.folder / "tiles")
            pack_mbtiles.main(self.folder / "tiles", self.folder / "packed.mbtiles")
        self.assertEqual(check_tiles.changed(self.live, self.folder / "packed.mbtiles"), (0, 0, 0))


if __name__ == "__main__":
    unittest.main()
