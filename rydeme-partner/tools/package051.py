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
    # Reuse only the verified shared libraries and licences from the R1 hotfix.
    with build.r1_archive() as archive:
        shared = {k:archive.read(k) for k in archive.namelist() if
                  (k.startswith("scripts/lib/") and k.endswith(".luau") and not Path(k).name.startswith("rdyeme_"))
                  or k in ("scripts/lib/ui_kit_atlas.png", "scripts/licenses/VISE.txt", "scripts/licenses/RydeME-Partner.txt")}
        assert len(shared) == 47
        if content.keys() & shared.keys():
            raise ValueError("Shared files overlap the managed runtime")
        content.update(shared)
    # The other 44 library files and VISE notice match the Windows 0.9.8 runner.
    comms = (root / "tools/vise-0.9.8/phone_comms.luau").read_bytes()
    if build.digest(comms) != "e7725e50f019aeddd12a7e5b820fd47c9dedd5f8b1b07669f1a6d265be8f0b19":
        raise ValueError("VISE library mismatch")
    content["scripts/lib/phone_comms.luau"] = comms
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
        assert (scripts / "lib/vise_helpers.luau").is_file()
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
