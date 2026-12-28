#!/usr/bin/env python3
"""Сравнивает новую карту с рабочей и не даёт выложить пустую или заметно меньшую.

    python3 map/check_tiles.py live.mbtiles region.mbtiles

Печатает таблицы (Markdown) и выходит с ошибкой, если у новой карты против рабочей:
- нет какого-то масштаба или слоя, который рисует стиль;
- на каком-то масштабе или в районе «Карт без сети» тайлов меньше, чем MIN_TILES от рабочей;
- данных всего, на масштабе, в районе или в слое (дороги, вода и т. д.) меньше, чем MIN_BYTES.

Районы — из приложения (MapRegions.swift), слои — из стиля (style/liberty.json).
"""

import json
import sqlite3
import sys
import zlib
from collections import Counter
from pathlib import Path

from region_sizes import MIN_ZOOM, PATTERN, REGIONS, tile

HERE = Path(__file__).resolve().parent
MAX_ZOOM = json.loads((HERE / "config.json").read_text())["maxzoom"]
MIN_TILES = 0.95
MIN_BYTES = 0.90


def varint(data: bytes, pos: int) -> tuple[int, int]:
    result = shift = 0
    while True:
        byte = data[pos]
        pos += 1
        result |= (byte & 0x7F) << shift
        if byte < 0x80:
            return result, pos
        shift += 7


def layer_sizes(data: bytes):
    """Имя и размер каждого слоя тайла (MVT: сообщение Tile, поле 3 — слой, в нём поле 1 — имя)."""
    pos = 0
    while pos < len(data):
        key, pos = varint(data, pos)
        size, pos = varint(data, pos)
        if key == 0x1A:
            inner = pos
            while inner < pos + size:
                field, inner = varint(data, inner)
                if field & 7 == 0:
                    _, inner = varint(data, inner)
                    continue
                length, inner = varint(data, inner)
                if field == 0x0A:
                    yield data[inner:inner + length].decode(), size
                    break
                inner += length
        pos += size


class TileSet:
    """Числа тайлов и байты карты: по масштабам, районам и слоям (слои — без сжатия)."""

    def __init__(self, path: Path, regions: list[dict]):
        self.tiles, self.bytes = Counter(), Counter()
        boxes = []
        for region in regions:
            for zoom in range(MIN_ZOOM, int(region["max"]) + 1):
                x0, y0 = tile(float(region["west"]), float(region["north"]), zoom)
                x1, y1 = tile(float(region["east"]), float(region["south"]), zoom)
                boxes.append((zoom, x0, x1, y0, y1, ("район", region["id"])))
        db = sqlite3.connect(path)
        for z, x, tms_y, data in db.execute("select zoom_level, tile_column, tile_row, tile_data from tiles"):
            y = (1 << z) - 1 - tms_y
            keys = [("всего", "всего"), ("масштаб", z)]
            keys += [key for zoom, x0, x1, y0, y1, key in boxes if zoom == z and x0 <= x <= x1 and y0 <= y <= y1]
            for key in keys:
                self.tiles[key] += 1
                self.bytes[key] += len(data)
            for name, size in layer_sizes(zlib.decompress(data, 47)):
                self.tiles["слой", name] += 1
                self.bytes["слой", name] += size
        db.close()


def changed(live: Path, new: Path) -> tuple[int, int, int]:
    """Сколько тайлов новых, изменится и нет в новой карте (последние остаются в бакете как были)."""
    db = sqlite3.connect(live)
    db.execute("attach ? as new", (str(new),))
    on = "a.zoom_level = b.zoom_level and a.tile_column = b.tile_column and a.tile_row = b.tile_row"
    count = lambda sql: db.execute(sql).fetchone()[0]
    same = count(f"select count(*) from main.tiles a join new.tiles b on {on}")
    differ = count(f"select count(*) from main.tiles a join new.tiles b on {on} where a.tile_data <> b.tile_data")
    result = count("select count(*) from new.tiles") - same, differ, count("select count(*) from main.tiles") - same
    db.close()
    return result


def compare(live: TileSet, new: TileSet, expected: list[tuple]) -> tuple[list[str], list[str]]:
    lines, problems = [], []
    for title in ("всего", "масштаб", "район", "слой"):
        lines += ["", f"| {title.capitalize()} | Тайлов было | стало | КБ было | стало | Данные |", "|---|---|---|---|---|---|"]
        for key in [key for key in expected if key[0] == title]:
            tiles, size = (live.tiles[key], new.tiles[key]), (live.bytes[key], new.bytes[key])
            share = f"{size[1] / size[0] - 1:+.1%}" if size[0] else "—"
            lines.append(f"| {key[1]} | {tiles[0]} | {tiles[1]} | {size[0] // 1024} | {size[1] // 1024} | {share} |")
            name = " ".join(map(str, key)) if title != "всего" else "вся карта"
            if not tiles[1]:
                problems.append(f"{name}: в новой карте пусто")
            elif title != "слой" and tiles[1] < tiles[0] * MIN_TILES:
                problems.append(f"{name}: тайлов {tiles[1]} вместо {tiles[0]}")
            elif size[1] < size[0] * MIN_BYTES:
                problems.append(f"{name}: данных {size[1] // 1024} КБ вместо {size[0] // 1024} КБ")
    return lines, problems


def main(live_path: Path, new_path: Path) -> None:
    regions = [match.groupdict() for match in PATTERN.finditer(REGIONS.read_text())]
    style = json.loads((HERE / "style" / "liberty.json").read_text())
    layers = sorted({layer["source-layer"] for layer in style["layers"] if "source-layer" in layer})
    if not regions or not layers:
        sys.exit("Не нашёл районы в MapRegions.swift или слои в стиле")
    live, new = TileSet(live_path, regions), TileSet(new_path, regions)
    if not live.tiles["всего", "всего"]:
        sys.exit("Рабочая карта пустая: сравнить не с чем")
    expected = [("всего", "всего")] + [("масштаб", zoom) for zoom in range(MAX_ZOOM + 1)]
    expected += [("район", region["id"]) for region in regions] + [("слой", name) for name in layers]
    lines, problems = compare(live, new, expected)
    added, differ, gone = changed(live_path, new_path)
    print("### Новая карта против рабочей")
    print(f"\nНовых тайлов {added}, изменится {differ}, нет в новой карте {gone}. Районов {len(regions)}.")
    print("\n".join(lines))
    if problems:
        print("\n**Выкладывать нельзя:**\n")
        print("\n".join(f"- {problem}" for problem in problems))
        for problem in problems:
            print(f"::error::{problem}", file=sys.stderr)
        sys.exit(1)
    print("\nПроверка пройдена: карта не меньше рабочей.")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(Path(sys.argv[1]), Path(sys.argv[2]))
