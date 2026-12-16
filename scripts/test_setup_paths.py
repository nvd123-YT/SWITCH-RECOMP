#!/usr/bin/env python3
"""Smoke-test setup.py's two macOS installation layouts using only the stdlib."""

from pathlib import Path
import runpy
import tempfile


def main() -> None:
    namespace = runpy.run_path("scripts/setup.py")
    find_data_dir = namespace["find_data_dir"]
    out_name = namespace.get("OUT_NAME", "YourGame")

    # RecompLauncher can install the release as a folder containing the .app.
    with tempfile.TemporaryDirectory(prefix="recomp-release-") as temp:
        root = Path(temp)
        app = root / "Game.app"
        macos = app / "Contents" / "MacOS"
        data = macos / f"{out_name}_data"
        data.mkdir(parents=True)
        (macos / out_name).write_bytes(b"test executable")
        found = Path(find_data_dir(str(root)))
        assert found == data, f"release-folder layout: expected {data}, got {found}"

    # It can also import the .app itself as the game's install folder.
    with tempfile.TemporaryDirectory(prefix="recomp-app-root-") as temp:
        app = Path(temp) / "Game.app"
        macos = app / "Contents" / "MacOS"
        data = macos / f"{out_name}_data"
        data.mkdir(parents=True)
        (macos / out_name).write_bytes(b"test executable")
        found = Path(find_data_dir(str(app)))
        assert found == data, f"app-root layout: expected {data}, got {found}"

    print("setup.py path smoke tests passed (release folder + standalone .app)")


if __name__ == "__main__":
    main()
