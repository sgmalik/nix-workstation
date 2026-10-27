#!/usr/bin/env bash

calculate_source_hash() {
  local source_dir="$1"

  /usr/bin/python3 - "$source_dir" <<'PY'
import hashlib
import os
import pathlib
import stat
import sys

root = pathlib.Path(sys.argv[1]).resolve()
excluded_names = {".git"}

digest = hashlib.sha256()
for path in sorted(root.rglob("*")):
    relative = path.relative_to(root)
    if any(part in excluded_names for part in relative.parts):
        continue
    if not path.is_file() and not path.is_symlink():
        continue

    relative_bytes = str(relative).encode()
    digest.update(len(relative_bytes).to_bytes(8, "big"))
    digest.update(relative_bytes)
    executable = bool(stat.S_IMODE(path.lstat().st_mode) & 0o111)
    digest.update(b"x" if executable else b"-")

    if path.is_symlink():
        contents = os.readlink(path).encode()
    else:
        contents = path.read_bytes()
    digest.update(len(contents).to_bytes(8, "big"))
    digest.update(contents)

print(digest.hexdigest())
PY
}
