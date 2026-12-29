#!/usr/bin/env python3
"""Папка тайлов {z}/{x}/{y}.pbf → один файл MBTiles: архив карты (обратное — dump_mbtiles.py).

    python3 map/pack_mbtiles.py TILES_DIR live.mbtiles
"""

import sqlite3
import sys
from pathlib import Path


def rows(folder: Path):
    for path in folder.glob("*/*/*.pbf"):
        z, x, y = int(path.parent.parent.name), int(path.parent.name), int(path.stem)
        yield z, x, (1 << z) - 1 - y, path.read_bytes()


def main(folder: Path, out: Path) -> None:
    out.unlink(missing_ok=True)
    db = sqlite3.connect(out)
    db.executescript(
        "create table metadata (name text, value text);"
        "create table tiles (zoom_level integer, tile_column integer, tile_row integer, tile_data blob);"
        "insert into metadata values ('name', 'Dalada'), ('format', 'pbf');"
    )
    db.executemany("insert into tiles values (?, ?, ?, ?)", rows(folder))
    db.execute("create unique index tile_index on tiles (zoom_level, tile_column, tile_row)")
    db.commit()
    count = db.execute("select count(*) from tiles").fetchone()[0]
    db.close()
    if not count:
        sys.exit(f"В {folder} нет тайлов")
    print(f"{count} тайлов → {out}, {out.stat().st_size / 1024 / 1024:.0f} МБ")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(Path(sys.argv[1]), Path(sys.argv[2]))
