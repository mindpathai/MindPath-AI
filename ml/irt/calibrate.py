"""
MindPath AI - OCI-R graded response model calibration (Module 5, IRT demonstration)
==================================================================================
Fits a graded response model to the 18 OCI-R items using two openly licensed,
English-language, item-level datasets, and checks the encoded OCI-R subscale key
against the same data.

THE PARAMETERS ARE FOR THE IRT DEMONSTRATION ONLY. The app's screening result
is the full OCI-R sum score placed in its published cut-off band
(lib/scoring/). These parameters are never used to produce a screening result.

Datasets (both CC BY 4.0; cite them wherever the parameters appear):
  - Scholl, Trier, Rushworth & Kolling (2022), PLOS Biology 20(3): e3001566,
    S2 Data (raw questionnaire answers), n = 795.
  - Henstridge et al. (2022/2024), University of Edinburgh DataShare,
    doi:10.7488/ds/7661, n = 390.

Usage (from the repository root, after ml/irt/fetch.py):
    python ml/irt/calibrate.py --data ml/data/irt --out ml/irt/output --replications 100
"""

import argparse
import datetime as dt
import hashlib
import json
import platform
import sys
from pathlib import Path

import numpy as np
import pandas as pd
import scipy

from diagnostics import (category_counts, key_check, marginal_reliability,
                         parallel_analysis, polychoric_matrix, q3, s_x2)
from grm import GRM

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent

DATASETS = {
    "scholl2022": {
        "file": "scholl2022_S2_Data.csv",
        "sha256": "605eb73408f325f6757bd5792cfdc7a73e76eccec92ecbbc433fd86bb9f4f7e1",
        "columns": [f"OCI.Q{i}" for i in range(1, 19)],
        "citation": ("Scholl, J., Trier, H. A., Rushworth, M. F. S., & Kolling, N. (2022). The effect of "
                     "apathy and compulsivity on planning and stopping in sequential decision-making. "
                     "PLOS Biology, 20(3), e3001566. https://doi.org/10.1371/journal.pbio.3001566 "
                     "(S2 Data: raw questionnaire answers)."),
        "licence": "CC BY 4.0 (article and supplementary files)",
        "url": "https://journals.plos.org/plosbiology/article/file?type=supplementary&id=10.1371/journal.pbio.3001566.s008",
        "sample": "Online Prolific participants (confirmation sample) who passed the authors' quality checks.",
    },
    "henstridge2022": {
        "file": "henstridge2022_open_data.csv",
        "sha256": "2412a0734fa769734896f055c9dcaeaae5a807ade9524f11e3d82d08887f7e54",
        "columns": None,                                   # OCIR_1_* .. OCIR_18_*, found by prefix
        "citation": ("Henstridge et al. Associations between obsessive-compulsive disorder, early life "
                     "stress, psychological variables and treatment resistance [dataset]. University of "
                     "Edinburgh DataShare, 2024. https://doi.org/10.7488/ds/7661"),
        "licence": "CC BY 4.0",
        "url": "https://datashare.ed.ac.uk/handle/10283/8698",
        "sample": ("Online survey, May-July 2022, of people with and without OCD (self-reported: "
                   "90 diagnosed, 112 not diagnosed, 188 no OCD)."),
    },
}


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def load(data_dir):
    frames = []
    for gid, (name, spec) in enumerate(DATASETS.items()):
        path = Path(data_dir) / spec["file"]
        got = sha256(path)
        if got != spec["sha256"]:
            sys.exit(f"{path}: checksum {got} does not match the pinned {spec['sha256']}")
        df = pd.read_csv(path, encoding_errors="replace")
        cols = spec["columns"] or sorted(
            [c for c in df.columns if c.startswith("OCIR_")], key=lambda c: int(c.split("_")[1]))
        if len(cols) != 18:
            sys.exit(f"{name}: expected 18 OCI-R columns, found {len(cols)}")
        X = df[cols].to_numpy(dtype=float)
        if np.nanmin(X) < 0 or np.nanmax(X) > 4:
            sys.exit(f"{name}: responses outside 0-4")
        frames.append((name, X, gid))
    return frames


def encoded_key():
    spec = json.loads((ROOT / "assets/instruments/oci_r.json").read_text(encoding="utf-8"))
    return {n: s["id"] for s in spec["subscales"]["list"] for n in s["items"]}


def recovery(model, n, reps, seed):
    """Simulate `reps` datasets of n people from the fitted item parameters
    (theta ~ N(0, 1)), refit each, and summarise how well parameters come back."""
    rng = np.random.default_rng(seed)
    a_hat, b_hat = [], []
    for r in range(reps):
        Xs = model.simulate(n, rng)
        if (np.array([[np.sum(Xs[:, j] == k) for k in range(5)] for j in range(18)]) == 0).any():
            continue                                        # a category never used: not estimable
        m = GRM(18).fit(Xs)
        a_hat.append(m.a)
        b_hat.append(-m.d / m.a[:, None])
        print(f"  recovery {r + 1}/{reps}", end="\r")
    a_hat, b_hat = np.array(a_hat), np.array(b_hat)
    b_true = -model.d / model.a[:, None]
    return {
        "replications_used": len(a_hat),
        "replications_requested": reps,
        "a_bias": (a_hat.mean(0) - model.a).tolist(),
        "a_rmse": np.sqrt(((a_hat - model.a) ** 2).mean(0)).tolist(),
        "a_empirical_sd": a_hat.std(0, ddof=1).tolist(),
        "b_bias": (b_hat.mean(0) - b_true).tolist(),
        "b_rmse": np.sqrt(((b_hat - b_true) ** 2).mean(0)).tolist(),
        "b_empirical_sd": b_hat.std(0, ddof=1).tolist(),
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[1])
    ap.add_argument("--data", default=str(ROOT / "ml/data/irt"))
    ap.add_argument("--out", default=str(HERE / "output"))
    ap.add_argument("--replications", type=int, default=100)
    ap.add_argument("--seed", type=int, default=20261210)
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    frames = load(args.data)
    X = np.vstack([f[1] for f in frames])
    groups = np.concatenate([np.full(len(f[1]), f[2]) for f in frames])
    key = encoded_key()
    report = {"datasets": {}}
    for name, Xd, _ in frames:
        report["datasets"][name] = {
            "n": int(len(Xd)),
            "complete_cases": int((~np.isnan(Xd).any(1)).sum()),
            "missing_responses": int(np.isnan(Xd).sum()),
        }
    print("Loaded:", {k: v["n"] for k, v in report["datasets"].items()}, "total", len(X))

    # -- sample size: category use -----------------------------------------
    counts = category_counts(X)
    report["category_counts"] = counts.tolist()

    # -- dimensionality and the subscale key -------------------------------
    print("Polychoric correlations ...")
    R, smoothed = polychoric_matrix(X)
    eig = np.sort(np.linalg.eigvalsh(R))[::-1]
    n_pa, obs, p95 = parallel_analysis(X, seed=args.seed)
    report["dimensionality"] = {
        "polychoric_smoothed": smoothed,
        "polychoric_eigenvalues": eig.tolist(),
        "first_to_second_eigen_ratio": float(eig[0] / eig[1]),
        "parallel_analysis_factors_pearson": n_pa,
    }
    print("Subscale key check ...")
    key_results = {}
    for label, Xk in [("pooled", X)] + [(n, Xd) for n, Xd, _ in frames]:
        Rk = R if label == "pooled" else polychoric_matrix(Xk)[0]
        rows, P, factor_of, distinct = key_check(Xk, Rk, key, n_factors=6)
        key_results[label] = {
            "items": rows,
            "item_rest_agree": sum(r["item_rest_ok"] for r in rows),
            "efa_agree": sum(r["efa_ok"] for r in rows),
            "subscales_on_distinct_factors": distinct,
            "pattern_loadings": P.round(3).tolist(),
        }
    report["key_check"] = key_results

    # -- the calibration ---------------------------------------------------
    print("Fitting the graded response model (2 groups) ...")
    model = GRM(18, n_groups=2).fit(X, groups)
    print("Standard errors (observed information) ...")
    se = model.standard_errors(X, groups)
    b, se_b = model.b_with_se()
    names = model.names()
    se_by = dict(zip(names, se))
    report["fit"] = {
        "loglik": model.final_loglik,
        "em_iterations": model.iterations,
        "converged": model.converged,
        "information_matrix_min_eigenvalue": model.hessian_min_eig,
        "group1_mean": float(model.mu[1]), "group1_mean_se": float(se_by["mu_g1"]),
        "group1_sd": float(model.sd[1]), "group1_sd_se": float(se_by["sd_g1"]),
        "marginal_reliability": marginal_reliability(model, X, groups),
    }
    print("Item fit (S-X2) and local dependence (Q3) ...")
    report["item_fit"] = s_x2(model, X, groups)
    Q3, q3_mean = q3(model, X, groups)
    within = [Q3[i - 1, j - 1] for i in key for j in key if i < j and key[i] == key[j]]
    between = [Q3[i - 1, j - 1] for i in key for j in key if i < j and key[i] != key[j]]
    flagged = [(i + 1, j + 1, float(Q3[i, j])) for i in range(18) for j in range(i + 1, 18)
               if Q3[i, j] > q3_mean + 0.2]
    report["local_dependence"] = {
        "q3_mean": q3_mean,
        "q3_mean_within_subscale": float(np.mean(within)),
        "q3_mean_between_subscales": float(np.mean(between)),
        "pairs_above_mean_plus_0_2": flagged,
    }

    # -- is the sample big enough? -----------------------------------------
    print(f"Parameter recovery, {args.replications} replications of n = {len(X)} ...")
    report["recovery"] = recovery(model, len(X), args.replications, args.seed)

    # -- robustness: each dataset alone -----------------------------------
    report["by_dataset"] = {}
    for name, Xd, _ in frames:
        m = GRM(18).fit(Xd)
        bd = -m.d / m.a[:, None]
        report["by_dataset"][name] = {
            "a": m.a.tolist(),
            "corr_a_with_pooled": float(np.corrcoef(m.a, model.a)[0, 1]),
            "corr_b_with_pooled": float(np.corrcoef(bd.ravel(), b.ravel())[0, 1]),
        }

    # -- write -------------------------------------------------------------
    # The scripts this calibration depends on (not the separate robustness check).
    scripts = {n: sha256(HERE / n) for n in ("fetch.py", "calibrate.py", "grm.py", "diagnostics.py")}
    params = {
        "purpose": "DEMONSTRATION ONLY - never used to produce a screening result",
        "screening_use": False,
        "instrument": "OCI-R (Foa et al., 2002), 18 items, responses 0-4",
        "model": "Graded response model (Samejima), marginal maximum likelihood, "
                 "61-node Gauss-Hermite quadrature, 2 groups",
        "scale": "theta ~ N(0, 1) in the Scholl et al. (2022) sample; the Edinburgh group's mean "
                 "and SD are estimated",
        "datasets": {k: {kk: v[kk] for kk in ("citation", "licence", "url", "sample", "sha256")}
                     | report["datasets"][k] for k, v in DATASETS.items()},
        "attribution": "Calibrated on data from Scholl et al. (2022) and Henstridge et al. "
                       "(University of Edinburgh, doi:10.7488/ds/7661), both CC BY 4.0.",
        "items": [
            {"item": j + 1, "subscale_encoded": key[j + 1],
             "a": float(model.a[j]), "a_se": float(se_by[f"a{j + 1}"]),
             "b": b[j].tolist(), "b_se": se_b[j].tolist(),
             "d": model.d[j].tolist(),
             "d_se": [float(se_by[f"d{j + 1}_{k}"]) for k in range(1, 5)]}
            for j in range(18)
        ],
        "group1_edinburgh": {"mean": report["fit"]["group1_mean"], "mean_se": report["fit"]["group1_mean_se"],
                             "sd": report["fit"]["group1_sd"], "sd_se": report["fit"]["group1_sd_se"]},
        "provenance": {
            "date": dt.date.today().isoformat(),
            "command": "python ml/irt/fetch.py && python ml/irt/calibrate.py "
                       f"--data ml/data/irt --out ml/irt/output --replications {args.replications} "
                       f"--seed {args.seed}",
            "scripts_sha256": scripts,
            "python": platform.python_version(),
            "numpy": np.__version__, "scipy": scipy.__version__, "pandas": pd.__version__,
        },
    }
    (out / "oci_r_grm_parameters.json").write_text(json.dumps(params, indent=2), encoding="utf-8")
    (out / "oci_r_calibration_diagnostics.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"\nWrote {out / 'oci_r_grm_parameters.json'} and the diagnostics file.")


if __name__ == "__main__":
    main()
