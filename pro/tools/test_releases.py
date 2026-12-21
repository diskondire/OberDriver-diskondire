"""Exercise real version transitions in empty ephemeral VISE fixtures."""
from pathlib import Path
import runpy
import tempfile

HERE = Path(__file__).resolve().parents[1]


def apply_for(version):
    base = HERE.parent / "releases" / "v0.2.3" if version == "0.2.3" else HERE / "dist"
    return runpy.run_path(str(base / f"RdyeMePartner-{version}.py"))["apply"]


def snapshot(root):
    return {p.relative_to(root): p.read_bytes() for p in root.rglob("*") if p.is_file()}


def test(versions):
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root/"vise-bundle.json").write_text('{"version":"0.9.1","target_build":"1.0.2.1"}')
        s = root / "scripts"
        for d in ("lib", "media", ".data"):
            (s / d).mkdir(parents=True)
        (s / "lib/vise_helpers.luau").write_bytes(b"VISE test")
        (s / ".data/profile.json").write_bytes(b'{"history":4}')
        (root / "save.sav").write_bytes(b"fixture")
        before = []
        for version in versions:
            apply = apply_for(version)
            before.append(snapshot(root))
            apply(root, "2")
            assert snapshot(root) == before[-1]
            apply(root, "1")
            assert version in apply(root, "2")
            release = tuple(map(int, version.split(".")))
            assert (s / "lib/rdyeme_group.luau").exists() == (release >= (0,3,0))
            assert (s / "lib/rdyeme_party.luau").exists() == (release >= (0,3,1))
            assert (s / "lib/rdyeme_profiles.luau").exists() == (release >= (0,3,3))
            assert (s / "lib/rdyeme_spawn.luau").exists() == (release >= (0,3,4,9))
            assert version in (s / "rdyeme_partner.luau").read_text(encoding="utf8")
            assert (root / "save.sav").read_bytes() == b"fixture"
        for version in reversed(versions):
            apply_for(version)(root, "3")
            assert snapshot(root) == before.pop()
        print("Verified install and byte-for-byte rollback", *versions)


if __name__ == "__main__":
    test(["0.2.3","0.2.4","0.3.0","0.3.1"])
    test(["0.2.3","0.3.1"])
    test(["0.3.0","0.3.1","0.3.2"])
    test(["0.3.3"])
    test(["0.3.3","0.3.4"])
    test(["0.3.4","0.3.4.1","0.3.4.2"])
    test(["0.3.4","0.3.4.2"])
    test(["0.3.4","0.3.4.1","0.3.4.2","0.3.4.3"])
    test(["0.3.2","0.3.3"])
    test(["0.3.1","0.3.2"])
    test(["0.3.4.7","0.3.4.8","0.3.4.9"])
    test(["0.3.4.7","0.3.4.9"])
    test(["0.3.4.7","0.3.4.8","0.3.4.9","0.3.4.10"])
    test(["0.3.4.8","0.3.4.10"])
    test(["0.3.4.9","0.3.4.10","0.3.4.11"])
