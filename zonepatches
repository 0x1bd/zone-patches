#!/usr/bin/env python3

import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
GAME_DIRECTORY = "steamapps/common/The Zone FPV"
EXECUTABLE = "thezone.x86_64"
GAME_FILES = (
    EXECUTABLE,
    "thezone.pck",
    "libsteam_api.so",
    "libgodotsteam.linux.template_release.x86_64.so",
)


def find_game() -> Path:
    if override := os.environ.get("ZONE_GAME_DIR"):
        candidates = [Path(override).expanduser()]
    else:
        data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
        candidates = [
            data / "Steam" / GAME_DIRECTORY,
            Path.home() / ".steam/steam" / GAME_DIRECTORY,
        ]
    for directory in candidates:
        if all((directory / name).is_file() for name in GAME_FILES):
            return directory.resolve()
    raise FileNotFoundError(
        "The native Linux game files were not found. Set ZONE_GAME_DIR to your The Zone FPV directory."
    )


def run(arguments: list[str]) -> int:
    game = find_game()
    with tempfile.TemporaryDirectory(prefix="zonepatches-") as temporary:
        runtime = Path(temporary)
        shutil.copy2(game / EXECUTABLE, runtime / EXECUTABLE)
        for name in GAME_FILES[1:]:
            (runtime / name).symlink_to(game / name)
        for name in ("maps2", "custom_maps", "custom_map_blender_template"):
            if (game / name).is_dir():
                (runtime / name).symlink_to(game / name, target_is_directory=True)

        script = json.dumps(f"*{ROOT / 'src/zone_patches.gd'}", ensure_ascii=False)
        (runtime / "override.cfg").write_text(
            f"[autoload]\n\nZonePatches={script}\n", encoding="utf-8"
        )
        environment = os.environ.copy()
        environment.setdefault("SteamAppId", "3491280")
        process = subprocess.Popen(
            [str(runtime / EXECUTABLE), *arguments], cwd=game, env=environment
        )

        def terminate(signum, _frame):
            process.send_signal(signum)

        previous_handler = signal.signal(signal.SIGTERM, terminate)
        try:
            status = process.wait()
        except KeyboardInterrupt:
            process.wait()
            return 130
        finally:
            signal.signal(signal.SIGTERM, previous_handler)
        return status if status >= 0 else 128 - status


if __name__ == "__main__":
    try:
        sys.exit(run(sys.argv[1:]))
    except OSError as error:
        sys.exit(f"ZonePatches: {error}")
