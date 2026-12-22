"""Build a manual ZIP from the verified runtime allowlist, never a game directory."""
import runpy
import tempfile
import zipfile
from pathlib import Path
import build

root = build.ROOT
name = "RydeME-Partner-0.5.1"
release = root.parent / "releases/v0.5.1"


def package():
    assert build.VERSION == "0.5.1"
    installer = root / "dist" / (name + ".py")
    build.build(installer)
    app = runpy.run_path(str(installer))
    files = app["package"]()[1]
    assert len(files) == 77
    assert all((Path(k).suffix in (".luau", ".png") or k.endswith("-LICENSE.txt")) and Path(k).name.startswith("rdyeme_")
               and Path(k).parent.as_posix() in (".", "lib", "media") for k in files)
    content = {"scripts/" + k: v for k, v in files.items()}
    content.update({"README.md": (release / "README.md").read_bytes(),
                    "LICENSE": (root / "LICENSE").read_bytes(), installer.name: installer.read_bytes()})
    path = release / (name + ".zip")
    with zipfile.ZipFile(path, "w") as archive:
        for key, data in sorted(content.items()):
            archive.writestr(zipfile.ZipInfo(key), data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with tempfile.TemporaryDirectory() as tmp, zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None and sorted(archive.namelist()) == sorted(content)
        assert all(archive.read(k) == v for k, v in content.items())
        game = Path(tmp)
        archive.extractall(game)
        scripts = game / "scripts"
        (scripts / "lib/vise_helpers.luau").write_bytes(b"fixture")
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
    (release / "SHA256SUMS").write_bytes((digest + "  " + path.name + chr(10)).encode())
    print(path.name, path.stat().st_size, digest)


if __name__ == "__main__":
    package()
