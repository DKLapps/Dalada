#!/usr/bin/env python3
"""Новая миграция встаёт после всех, что уже есть в основной ветке.

Supabase применяет миграции по времени в начале имени (14 цифр). Имена в папке ушли вперёд
календаря, поэтому миграция с сегодняшней датой встала бы раньше уже применённых.

    git fetch origin main
    python3 supabase/scripts/check_migration_order.py            # сравнить с origin/main
    python3 supabase/scripts/check_migration_order.py <коммит>   # с другим коммитом (так делает CI)

Новые файлы — те, которых нет в <коммите>; незакоммиченные тоже считаются. История не нужна,
хватает одного коммита (`git fetch --depth=1`).
"""

import re
import subprocess
import sys
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "supabase/migrations"
NAME = re.compile(r"(\d{14})_[a-z0-9_]+\.sql")


def problems(base: set[str], current: set[str]) -> list[str]:
    """Что не так с миграциями, которых ещё нет в основной ветке."""
    added = sorted(current - base)
    found = [f"{name}: имя не вида ГГГГММДДччммсс_<что_делает>.sql" for name in added if not NAME.fullmatch(name)]
    if not base:
        return found
    last = max(base)
    found += [
        f"{name}: не позже {last}, последней в основной ветке"
        for name in added
        if NAME.fullmatch(name) and name[:14] <= last[:14]
    ]
    return found


def next_stamp(last: str) -> str:
    """Следующий день после последней миграции — так же называют свои миграции places.py и photos.py."""
    day = datetime.strptime(last[:8], "%Y%m%d") + timedelta(days=1)
    return day.strftime("%Y%m%d") + "100000"


def main(argv: list[str]) -> int:
    ref = argv[0] if argv else "origin/main"
    listed = subprocess.run(
        ["git", "ls-tree", "--name-only", ref, f"{FOLDER}/"], cwd=ROOT, capture_output=True, text=True
    )
    if listed.returncode != 0:
        print(f"Нет коммита {ref} для сравнения: {listed.stderr.strip()}", file=sys.stderr)
        return 2
    base = {Path(line).name for line in listed.stdout.splitlines() if line.endswith(".sql")}
    current = {path.name for path in (ROOT / FOLDER).glob("*.sql")}
    found = problems(base, current)
    for line in found:
        print(f"::error::{line}")
    if found:
        if base:
            print(f"Переименуйте: свободно, например, {next_stamp(max(base | current))}_<что_делает>.sql")
        return 1
    print(f"Новых миграций: {len(current - base)}, порядок верный")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
