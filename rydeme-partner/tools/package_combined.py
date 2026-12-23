"""Build the combined Windows download from the two verified distributions."""
import zipfile

import build
import package051


def package():
    package051.package()
    root = build.ROOT
    folder = root / "releases" / ("v" + build.VERSION)
    name = package051.name
    dist = package051.release
    output = folder / (name + ".zip")
    installer = name + ".py"
    sync = (root / "tools/sync.py").read_text(encoding="utf8")
    sync = sync.replace("Run from source after build.py, pointing at the selected scripts folder.",
                        "Point at the selected scripts folder. Keep the installer in the parent folder.")
    sync = sync.replace("import build\n", "").replace(
        'build.ROOT/"dist"/f"RydeME-Partner-{build.VERSION}.py"',
        f'Path(__file__).resolve().parents[1]/"{installer}"')
    if "build." in sync or installer not in sync:
        raise ValueError("Check standalone settings companion import")
    files = {
        installer: (dist / installer).read_bytes(),
        "README.txt": (folder / "README.txt").read_text(encoding="ascii").encode(),
        "LICENSE.txt": (root / "LICENSE").read_bytes(),
        "Optional/messages.json": (root / "scripts/rydeme/config/messages.json").read_bytes(),
        "Optional/sync.py": sync.encode(),
    }
    with zipfile.ZipFile(dist / output.name) as manual:
        for key in manual.namelist():
            files["Manual Installation/" + key] = manual.read(key)
    files["SHA256SUMS.txt"] = "".join(
        f"{build.digest(data)}  {key}\n" for key, data in sorted(files.items())
    ).encode()
    with zipfile.ZipFile(output, "w") as archive:
        for key, data in sorted(files.items()):
            info = zipfile.ZipInfo(key)
            info.create_system = 3
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(output) as archive:
        assert archive.testzip() is None and archive.namelist() == sorted(files)
        assert all(archive.read(k) == data for k, data in files.items())
    checksum = build.digest(output.read_bytes())
    (folder / "SHA256SUMS.txt").write_bytes(f"{checksum}  {output.name}\n".encode())
    print(output, output.stat().st_size, checksum)


if __name__ == "__main__":
    package()
