"""Build a manual ZIP from the verified runtime allowlist, never a game directory."""
import runpy
import tempfile
import zipfile
from pathlib import Path
import build

root = build.ROOT
name = "RydeME-Partner-" + build.VERSION
release = root / "dist"


def package():
    installer = root / "dist" / (name + ".py")
    build.build(installer)
    app = runpy.run_path(str(installer))
    files = app["package"]()[1]
    if files != build.runtime_data():
        raise ValueError("Installer payload differs from the reviewed runtime")
    assert all(((Path(k).suffix in (".luau", ".png") or k.endswith("-LICENSE.txt"))
                and Path(k).name.startswith("rdyeme_") and Path(k).parent.as_posix() in (".", "licenses", "rydeme/media", "rydeme/media/icons", "rydeme/media/branding"))
               or (Path(k).parent.parent.as_posix()=="lib/rydeme"
                   and Path(k).suffix==".luau") for k in files)
    content = {"scripts/" + k: v for k, v in files.items()}
    # The runner owns shared VISE libraries. Never downgrade them on manual install.
    path = release / (name + ".zip")
    with zipfile.ZipFile(path, "w") as archive:
        for key, data in sorted(content.items()):
            info = zipfile.ZipInfo(key)
            info.create_system = 3
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with tempfile.TemporaryDirectory() as tmp, zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None and sorted(archive.namelist()) == sorted(content)
        assert all(archive.read(k) == v for k, v in content.items())
        game = Path(tmp)
        archive.extractall(game)
        scripts = game / "scripts"
        for module in ("vise_helpers.luau", "game_ui.luau"):
            with (scripts/"lib"/module).open("xb") as stream:
                stream.write(b"runner-owned")
        assert build.VERSION in app["apply"](game, "2")
        assert not (scripts / ".data").exists()
        (scripts / ".data").mkdir()
        for key in ["rdyeme_partner.json", "rdyeme_drivers.json"]:
            (scripts / ".data" / key).write_bytes(b'{"preserve":true}')
        archive.extractall(game)
        app["apply"](game, "3")
        for key in ["rdyeme_partner.json", "rdyeme_drivers.json"]:
            assert (scripts / ".data" / key).read_bytes() == b'{"preserve":true}'
        assert not any((scripts / k).exists() for k in files)
    digest = build.digest(path.read_bytes())
    checksums = "".join(f"{build.digest(item.read_bytes())}  {item.name}\n" for item in (installer,path))
    (release / "SHA256SUMS").write_bytes(checksums.encode("ascii"))
    print(path.name, path.stat().st_size, digest)


if __name__ == "__main__":
    package()
