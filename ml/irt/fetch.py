"""
Downloads the two CC BY 4.0 OCI-R item-level datasets used by calibrate.py into
ml/data/irt/ (git-ignored), and checks each against a pinned SHA-256 so the
calibration always runs on exactly the files it was built on.

Usage (from the repository root):
    python ml/irt/fetch.py --out ml/data/irt                  # the two calibration datasets
    python ml/irt/fetch.py --out ml/data/irt --with-mendeley  # plus the robustness-check set
"""

import argparse
import hashlib
import sys
import urllib.request
from pathlib import Path

FILES = {
    "scholl2022_S2_Data.csv": (
        "https://journals.plos.org/plosbiology/article/file?type=supplementary&id=10.1371/journal.pbio.3001566.s008",
        "605eb73408f325f6757bd5792cfdc7a73e76eccec92ecbbc433fd86bb9f4f7e1"),
    "henstridge2022_open_data.csv": (
        "https://datashare.ed.ac.uk/bitstreams/36aaa96c-5196-4e61-87d5-baf04dc6c275/download",
        "2412a0734fa769734896f055c9dcaeaae5a807ade9524f11e3d82d08887f7e54"),
    "henstridge2022_data_dictionary.csv": (
        "https://datashare.ed.ac.uk/bitstreams/092cb8b7-ecf5-4d20-abb3-85caadfe6953/download",
        "13bb58dc15b68ebe699ecae2cd8f629f67885c5ea243da8e462942951976d561"),
}

# Secondary robustness check only (robustness_mendeley.py); never pooled.
MENDELEY = {
    "mendeley_rw8g277bv6_study2.xlsx": (
        "https://data.mendeley.com/public-files/datasets/rw8g277bv6/files/1a85661c-2399-45fd-900e-9d2c38a2304d/file_downloaded",
        "b8146acd18607953837dc047e7f15fdeb70a25de5b4d256aea2390ca677bb21c"),
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="ml/data/irt")
    ap.add_argument("--with-mendeley", action="store_true",
                    help="also fetch the secondary robustness-check dataset")
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    bad = False
    files = FILES | (MENDELEY if args.with_mendeley else {})
    for name, (url, want) in files.items():
        path = out / name
        if not path.exists():
            req = urllib.request.Request(url, headers={"User-Agent": "MindPathAI-FYP/1.0"})
            with urllib.request.urlopen(req, timeout=180) as r:
                path.write_bytes(r.read())
        got = hashlib.sha256(path.read_bytes()).hexdigest()
        ok = got == want
        bad |= not ok
        print(f"{'ok ' if ok else 'BAD'} {name}  {got}")
    if bad:
        sys.exit("A file does not match its pinned checksum; the source may have changed.")


if __name__ == "__main__":
    main()
