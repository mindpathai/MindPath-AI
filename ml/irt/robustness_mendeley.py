"""
SECONDARY robustness check for the OCI-R calibration. Not part of it.

Fits the same graded response model, on its own, to Study 2 of
    Szabo, A., & Granziol, U. (2026). Second-by-Second Sensitivity Analysis of Response
    Time in Online Psychological Research [dataset]. Mendeley Data.
    https://doi.org/10.17632/rw8g277bv6 (CC BY 4.0), n = 5,062,
and compares its item parameters with the main calibration.

Why it is only a check and is never pooled: the respondents are physically active
adults surveyed in 13 languages across 54 countries, so many answered a translated
OCI-R (the share answering in English was not checked); and the columns are named OCI_M_1..18 with no explanation of the "_M".
Agreement with the main calibration is reassuring; disagreement would not overrule it.

Usage (from the repository root, after `python ml/irt/fetch.py --with-mendeley`):
    python ml/irt/robustness_mendeley.py --xlsx ml/data/irt/mendeley_rw8g277bv6_study2.xlsx
"""

import argparse
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path

import numpy as np

from grm import GRM

HERE = Path(__file__).resolve().parent


def read_xlsx_columns(path, prefix):
    """Columns whose header starts with `prefix`, from the first sheet, using only
    the standard library (no spreadsheet package needed)."""
    z = zipfile.ZipFile(path)
    shared = []
    if "xl/sharedStrings.xml" in z.namelist():
        xml = z.read("xl/sharedStrings.xml").decode("utf-8", "replace")
        shared = [re.sub(r"<[^>]+>", "", s) for s in re.findall(r"<si>(.*?)</si>", xml, re.S)]
    sheet = sorted(n for n in z.namelist() if n.startswith("xl/worksheets/sheet"))[0]
    xml = z.read(sheet).decode("utf-8", "replace")

    def col(ref):
        n = 0
        for ch in re.match(r"[A-Z]+", ref).group(0):
            n = n * 26 + ord(ch) - 64
        return n - 1

    rows = []
    for row in re.finditer(r"<row[^>]*>(.*?)</row>", xml, re.S):
        cells = {}
        for c in re.finditer(r'<c r="([A-Z]+\d+)"([^>]*?)(?:/>|>(.*?)</c>)', row.group(1), re.S):
            ref, attrs, body = c.group(1), c.group(2), c.group(3) or ""
            v = re.search(r"<v>(.*?)</v>", body)
            t = re.search(r"<t[^>]*>(.*?)</t>", body)
            cells[col(ref)] = (shared[int(v.group(1))] if 't="s"' in attrs and v
                               else (t.group(1) if t else (v.group(1) if v else None)))
        rows.append(cells)
    header = rows[0]
    idx = sorted((i for i, h in header.items() if h and h.startswith(prefix)),
                 key=lambda i: int(header[i].rsplit("_", 1)[1]))
    data = np.array([[float(r[i]) if r.get(i) not in (None, "") else np.nan for i in idx]
                     for r in rows[1:]])
    return [header[i] for i in idx], data


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--xlsx", default="ml/data/irt/mendeley_rw8g277bv6_study2.xlsx")
    ap.add_argument("--main", default=str(HERE / "output/oci_r_grm_parameters.json"))
    ap.add_argument("--out", default=str(HERE / "output/robustness_mendeley.json"))
    args = ap.parse_args()

    names, X = read_xlsx_columns(args.xlsx, "OCI_M_")
    if len(names) != 18 or np.nanmin(X) < 0 or np.nanmax(X) > 4:
        sys.exit(f"Unexpected OCI_M columns or values: {names}, {np.nanmin(X)}..{np.nanmax(X)}")
    main_params = json.loads(Path(args.main).read_text(encoding="utf-8"))
    a_main = np.array([it["a"] for it in main_params["items"]])
    b_main = np.array([it["b"] for it in main_params["items"]])

    m = GRM(18).fit(X)
    b = -m.d / m.a[:, None]
    result = {
        "status": "SECONDARY robustness check only; not pooled into the calibration",
        "dataset": "Szabo & Granziol (2026), Mendeley Data, doi:10.17632/rw8g277bv6, Study 2 (CC BY 4.0)",
        "caveats": ["physically active adults, 54 countries, 13 survey languages (the share answering in English was not checked)",
                    "columns named OCI_M_1..18; the meaning of '_M' is not documented"],
        "xlsx_sha256": hashlib.sha256(Path(args.xlsx).read_bytes()).hexdigest(),
        "n": int(len(X)),
        "corr_a_with_main": float(np.corrcoef(m.a, a_main)[0, 1]),
        "corr_b_with_main": float(np.corrcoef(b.ravel(), b_main.ravel())[0, 1]),
        "mean_abs_diff_a": float(np.abs(m.a - a_main).mean()),
        "a": m.a.tolist(),
        "b": b.tolist(),
    }
    Path(args.out).write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(json.dumps({k: v for k, v in result.items() if k not in ("a", "b")}, indent=2))


if __name__ == "__main__":
    main()
