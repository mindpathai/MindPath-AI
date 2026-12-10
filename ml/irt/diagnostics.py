"""
Diagnostics for the OCI-R calibration: polychoric correlations, an exploratory
factor analysis that tests the encoded subscale key, and IRT model fit
(S-X2 item fit, Yen's Q3 local dependence, marginal reliability).

Pure numpy/scipy. Every function documents what it computes; nothing here
changes the data.
"""

import numpy as np
from numpy.polynomial.legendre import leggauss
from scipy.optimize import minimize_scalar
from scipy.stats import chi2, norm

from grm import cat_probs

# ------------------------------------------------------------------ polychoric
_GL_X, _GL_W = leggauss(24)


def _bvn_cdf(h, k, rho):
    """Bivariate standard normal CDF Phi2(h, k; rho), vectorised over h, k.
    Uses Phi2 = Phi(h)Phi(k) + (1/2pi) int_0^rho exp(-(h^2-2rhk+k^2)/(2(1-r^2)))/sqrt(1-r^2) dr,
    integrated by 24-point Gauss-Legendre. Accurate for |rho| < 0.99."""
    h, k = np.clip(h, -9, 9), np.clip(k, -9, 9)
    r = 0.5 * rho * (_GL_X + 1)                               # nodes on [0, rho]
    w = 0.5 * rho * _GL_W
    hh, kk = h[..., None], k[..., None]
    one = 1 - r ** 2
    f = np.exp(-(hh ** 2 - 2 * r * hh * kk + kk ** 2) / (2 * one)) / np.sqrt(one)
    return norm.cdf(h) * norm.cdf(k) + (f * w).sum(-1) / (2 * np.pi)


def _thresholds(x, cats):
    p = np.array([(x <= c).mean() for c in cats[:-1]])
    return np.concatenate([[-np.inf], norm.ppf(np.clip(p, 1e-6, 1 - 1e-6)), [np.inf]])


def polychoric_pair(x, y):
    ok = ~(np.isnan(x) | np.isnan(y))
    x, y = x[ok], y[ok]
    cx, cy = np.unique(x), np.unique(y)
    tx, ty = _thresholds(x, cx), _thresholds(y, cy)
    n = np.array([[np.sum((x == a) & (y == b)) for b in cy] for a in cx])
    H, K = np.meshgrid(tx, ty, indexing="ij")

    def nll(rho):
        F = _bvn_cdf(H, K, rho)
        p = F[1:, 1:] - F[:-1, 1:] - F[1:, :-1] + F[:-1, :-1]
        return -(n * np.log(np.clip(p, 1e-300, None))).sum()

    return minimize_scalar(nll, bounds=(-0.98, 0.98), method="bounded").x


def polychoric_matrix(X):
    J = X.shape[1]
    R = np.eye(J)
    for i in range(J):
        for j in range(i + 1, J):
            R[i, j] = R[j, i] = polychoric_pair(X[:, i], X[:, j])
    vals, vecs = np.linalg.eigh(R)
    smoothed = bool(vals.min() <= 0)
    if smoothed:                                               # nearest positive definite
        vals = np.clip(vals, 1e-3, None)
        R = vecs @ np.diag(vals) @ vecs.T
        s = np.sqrt(np.diag(R))
        R = R / np.outer(s, s)
    return R, smoothed


# ------------------------------------------------------------------ factor analysis
def paf(R, m, max_iter=1000, tol=1e-7):
    """Principal axis factoring of correlation matrix R with m factors."""
    h2 = 1 - 1 / np.diag(np.linalg.inv(R))                    # squared multiple correlations
    for _ in range(max_iter):
        Rr = R.copy()
        np.fill_diagonal(Rr, h2)
        vals, vecs = np.linalg.eigh(Rr)
        idx = np.argsort(vals)[::-1][:m]
        L = vecs[:, idx] * np.sqrt(np.clip(vals[idx], 0, None))
        new = (L ** 2).sum(1)
        if np.max(np.abs(new - h2)) < tol:
            break
        h2 = new
    return L


def varimax(L, max_iter=1000, tol=1e-8):
    """Kaiser-normalised varimax rotation."""
    h = np.sqrt((L ** 2).sum(1, keepdims=True))
    A = L / h
    p, m = A.shape
    T = np.eye(m)
    obj = 0
    for _ in range(max_iter):
        B = A @ T
        U, s, Vt = np.linalg.svd(A.T @ (B ** 3 - B @ np.diag((B ** 2).sum(0)) / p))
        T = U @ Vt
        if s.sum() < obj * (1 + tol):
            break
        obj = s.sum()
    return (A @ T) * h


def promax(L, power=4):
    """Promax oblique rotation (as in R's stats::promax). Returns pattern loadings."""
    Lv = varimax(L)
    Q = Lv * np.abs(Lv) ** (power - 1)
    U = np.linalg.lstsq(Lv, Q, rcond=None)[0]
    d = np.diag(np.linalg.inv(U.T @ U))
    U = U @ np.diag(np.sqrt(d))
    return Lv @ U


def parallel_analysis(X, n_sims=200, seed=1):
    """Horn's parallel analysis on Pearson correlations (complete cases): factors
    whose eigenvalue beats the 95th percentile of column-permuted data."""
    rng = np.random.default_rng(seed)
    Xc = X[~np.isnan(X).any(1)]
    obs = np.sort(np.linalg.eigvalsh(np.corrcoef(Xc.T)))[::-1]
    sims = np.empty((n_sims, X.shape[1]))
    for s in range(n_sims):
        P = np.column_stack([rng.permutation(c) for c in Xc.T])
        sims[s] = np.sort(np.linalg.eigvalsh(np.corrcoef(P.T)))[::-1]
    p95 = np.percentile(sims, 95, axis=0)
    above = obs > p95
    return int(np.argmin(above)) if not above.all() else len(obs), obs, p95


def key_check(X, R, key, n_factors):
    """Tests an item -> subscale key two ways.

    1. Item-rest: each item's correlation with the rest of its own subscale must
       exceed its correlation with every other subscale's total.
    2. EFA (PAF + promax): each item's largest pattern loading must fall on the
       factor that most of its keyed subscale-mates load on.
    """
    subs = sorted(set(key.values()))
    items = sorted(key)
    totals = {s: np.nansum(X[:, [i - 1 for i in items if key[i] == s]], axis=1) for s in subs}
    rows = []
    for i in items:
        x = X[:, i - 1]
        own = key[i]
        rest = totals[own] - np.nan_to_num(x)
        ok = ~np.isnan(x)
        r_own = np.corrcoef(x[ok], rest[ok])[0, 1]
        r_other = {s: np.corrcoef(x[ok], totals[s][ok])[0, 1] for s in subs if s != own}
        best_other = max(r_other, key=r_other.get)
        rows.append({"item": i, "keyed": own, "r_own_rest": r_own,
                     "best_other": best_other, "r_best_other": r_other[best_other],
                     "item_rest_ok": bool(r_own > r_other[best_other])})
    P = promax(paf(R, n_factors))
    primary = np.abs(P).argmax(1)
    factor_of = {}
    for s in subs:                                              # majority factor per subscale
        fs = [primary[i - 1] for i in items if key[i] == s]
        factor_of[s] = max(set(fs), key=fs.count)
    for row in rows:
        row["efa_factor"] = int(primary[row["item"] - 1])
        row["efa_loading"] = float(P[row["item"] - 1, primary[row["item"] - 1]])
        row["efa_ok"] = bool(primary[row["item"] - 1] == factor_of[row["keyed"]])
    distinct = len(set(factor_of.values())) == len(subs)
    return rows, P, factor_of, distinct


# ------------------------------------------------------------------ IRT fit
def category_counts(X, K=5):
    return np.array([[int(np.sum(X[:, j] == k)) for k in range(K)] for j in range(X.shape[1])])


def lord_wingersky(model, items):
    """Summed-score distribution over `items` at each quadrature node: (Q, S)."""
    Q = len(model.theta)
    f = np.ones((Q, 1))
    for j in items:
        P = cat_probs(model.a[j], model.d[j], model.theta)    # (Q, K)
        g = np.zeros((Q, f.shape[1] + model.K - 1))
        for k in range(model.K):
            g[:, k:k + f.shape[1]] += f * P[:, [k]]
        f = g
    return f


def s_x2(model, X, groups):
    """Orlando & Thissen S-X2 item fit on complete cases, group-0 prior weights
    replaced by each person's own group prior. Adjacent summed-score groups are
    merged until every expected cell count is at least 1."""
    ok = ~np.isnan(X).any(1)
    Xc, gc = X[ok].astype(int), groups[ok]
    N, J = Xc.shape
    S = Xc.sum(1)
    prior = np.exp(model._log_prior())                          # (G, Q)
    full = lord_wingersky(model, range(J))                      # (Q, Smax+1)
    out = []
    for j in range(J):
        rest = lord_wingersky(model, [i for i in range(J) if i != j])
        P = cat_probs(model.a[j], model.d[j], model.theta)
        smax = full.shape[1]
        E = np.zeros((smax, model.K))
        O = np.zeros((smax, model.K))
        for g in np.unique(gc):
            w = prior[g]
            denom = full.T @ w                                  # P(S = s)
            for s in range(smax):
                n_gs = np.sum((S == s) & (gc == g))
                if n_gs == 0 or denom[s] <= 0:
                    continue
                for k in range(model.K):
                    if 0 <= s - k < rest.shape[1]:
                        E[s, k] += n_gs * (P[:, k] * rest[:, s - k] * w).sum() / denom[s]
        for s in range(smax):
            for k in range(model.K):
                O[s, k] = np.sum((S == s) & (Xc[:, j] == k))
        # merge adjacent score groups until every expected count >= 1
        groups_ = [[s] for s in range(smax) if E[s].sum() > 0]
        changed = True
        while changed and len(groups_) > 1:
            changed = False
            for idx in range(len(groups_)):
                e = E[groups_[idx]].sum(0)
                if (e < 1).any():
                    nb = idx + 1 if idx + 1 < len(groups_) else idx - 1
                    lo, hi = sorted([idx, nb])
                    groups_[lo] = groups_[lo] + groups_[hi]
                    del groups_[hi]
                    changed = True
                    break
        stat = 0.0
        for grp in groups_:
            e, o = E[grp].sum(0), O[grp].sum(0)
            keep = e > 0
            stat += (((o - e) ** 2)[keep] / e[keep]).sum()
        df = len(groups_) * (model.K - 1) - model.K
        p = float(chi2.sf(stat, df)) if df > 0 else float("nan")
        rmsea = float(np.sqrt(max(stat - df, 0) / (df * (N - 1)))) if df > 0 else float("nan")
        out.append({"item": j + 1, "s_x2": float(stat), "df": int(df), "p": p, "rmsea": rmsea})
    return out


def q3(model, X, groups):
    """Yen's Q3: correlations of item residuals (observed minus expected score at
    the person's EAP theta). Returns the matrix and its off-diagonal mean."""
    th, _ = model.eap(X, groups)
    J = X.shape[1]
    resid = np.full(X.shape, np.nan)
    for j in range(J):
        P = cat_probs(model.a[j], model.d[j], th)
        resid[:, j] = X[:, j] - P @ np.arange(model.K)
    ok = ~np.isnan(resid).any(1)
    M = np.corrcoef(resid[ok].T)
    off = M[~np.eye(J, dtype=bool)]
    return M, float(off.mean())


def marginal_reliability(model, X, groups):
    th, psd = model.eap(X, groups)
    return float(np.var(th) / (np.var(th) + np.mean(psd ** 2)))
