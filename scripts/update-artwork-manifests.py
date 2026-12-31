"""Refresh artwork digests in the remote manifest and sync bundled AirPods assets.

Run from anywhere: python3 scripts/update-artwork-manifests.py
"""
import hashlib
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_DIR = ROOT / "site" / "artworks"
SITE_MANIFEST = SITE_DIR / "manifest.json"
BUNDLED_DIR = ROOT / "Resources" / "Artworks"
BUNDLED_MANIFEST = BUNDLED_DIR / "manifest.json"


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def dump(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main():
    manifest = json.loads(SITE_MANIFEST.read_text(encoding="utf-8"))
    products = manifest.get("products", [])
    if not products:
        sys.exit("site/artworks/manifest.json has no products")

    seen = set()
    bundled = []
    BUNDLED_DIR.mkdir(parents=True, exist_ok=True)
    for product in products:
        pid = product.get("id")
        if not pid or pid in seen:
            sys.exit(f"duplicate or missing product id: {pid!r}")
        seen.add(pid)

        name = product.get("file", "")
        if not name or "/" in name or "\\" in name or ".." in name:
            sys.exit(f"invalid file name for {pid}: {name!r}")
        source = SITE_DIR / name
        if not source.is_file():
            sys.exit(f"missing artwork file: {source}")

        product["size"] = source.stat().st_size
        product["sha256"] = sha256(source)
        if product.get("bundled"):
            shutil.copyfile(source, BUNDLED_DIR / name)
            bundled.append({key: value for key, value in product.items() if key != "bundled"})

    dump(SITE_MANIFEST, manifest)
    dump(BUNDLED_MANIFEST, {"version": manifest.get("version", 1), "products": bundled})

    keep = {product["file"] for product in bundled} | {"manifest.json"}
    for stale in BUNDLED_DIR.iterdir():
        if stale.name not in keep:
            stale.unlink()

    print(f"site: {len(products)} products, bundled: {len(bundled)}")


if __name__ == "__main__":
    main()
