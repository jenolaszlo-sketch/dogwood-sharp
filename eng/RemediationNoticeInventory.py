"""Record the locked native dependency graph and preserve its available notice files."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

TARGETS = {
    "win-x64": "x86_64-pc-windows-msvc",
    "linux-x64": "x86_64-unknown-linux-gnu",
}
NOTICE_PREFIXES = ("LICENSE", "LICENCE", "NOTICE", "COPYING", "COPYRIGHT", "UNLICENSE")


def notice_paths(directory):
    return {f for f in directory.iterdir() if f.is_file() and f.name.upper().startswith(NOTICE_PREFIXES)}


def collect(destination, rid, target):
    manifest = Path("native/dogwoodsharp-bridge/Cargo.toml")
    command = ["cargo", "metadata", "--locked", "--format-version", "1",
               "--manifest-path", str(manifest), "--filter-platform", target]
    graph = json.loads(subprocess.check_output(command))
    packages = {package["id"]: package for package in graph["packages"]}
    nodes = {node["id"]: node for node in graph["resolve"]["nodes"]}
    root = graph["resolve"]["root"]
    pending = [root]
    seen = set()
    for package_id in iter(lambda: pending.pop() if pending else None, None):
        if package_id in seen:
            continue
        seen.add(package_id)
        for dependency in nodes[package_id]["deps"]:
            if any(edge["kind"] in (None, "build") for edge in dependency["dep_kinds"]):
                pending.append(dependency["pkg"])

    out = destination / rid
    out.mkdir(parents=True, exist_ok=True)
    records = []
    for package_id in sorted(seen):
        if package_id == root:
            continue
        package = packages[package_id]
        crate = Path(package["manifest_path"]).parent
        files = notice_paths(crate)
        license_file = package.get("license_file")
        if license_file:
            license_path = crate / license_file
            if license_path.is_file():
                files.add(license_path)
        source = package["source"]
        if not files and source and source.startswith("git+"):
            checkout = next((p for p in (crate, *crate.parents) if (p / ".git").exists()), None)
            if checkout:
                files.update(notice_paths(checkout))
        component = out / f"{package['name']}-{package['version']}"
        texts = []
        for source_file in sorted(files):
            component.mkdir(parents=True, exist_ok=True)
            basename = source_file.name if source_file.suffix else source_file.name + ".txt"
            saved = component / basename
            if saved.exists():
                if saved.read_bytes() != source_file.read_bytes():
                    raise RuntimeError(f"Different notice texts share the name {saved}")
            else:
                shutil.copyfile(source_file, saved)
            texts.append({"path": saved.relative_to(destination).as_posix(),
                          "originalName": source_file.name, "sha256": hashlib.sha256(saved.read_bytes()).hexdigest()})
        records.append({"id": package_id, "name": package["name"], "version": package["version"],
                        "source": source, "declaredLicense": package.get("license"), "texts": texts})
    if not records:
        raise RuntimeError(f"No native dependencies resolved for {target}")
    lock = manifest.with_name("Cargo.lock").read_bytes().replace(b"\r\n", b"\n")
    inventory = {
        "rid": rid, "target": target, "cargoLockSha256": hashlib.sha256(lock).hexdigest(),
        "scope": "Locked normal and build dependency closure for the named target",
        "dependencies": records,
        "textReviewRequired": [entry["id"] for entry in records if not entry["texts"]]
    }
    (out / "inventory.json").write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    print(f"{rid}: {len(records)} dependencies; {len(inventory['textReviewRequired'])} need notice text review")


if __name__ == "__main__":
    for runtime, rust_target in TARGETS.items():
        collect(Path(sys.argv[1]), runtime, rust_target)
