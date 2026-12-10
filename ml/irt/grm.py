"""
Graded response model (Samejima, 1969) fitted by marginal maximum likelihood.

Model, for item j with categories 0..K-1 and latent trait theta:
    P(X_j >= k | theta) = logistic(a_j * theta + d_jk),  k = 1..K-1,  d_j1 > ... > d_j,K-1
    P(X_j  = k | theta) = P(X_j >= k) - P(X_j >= k+1)
Reported in the usual IRT form b_jk = -d_jk / a_j (category boundary locations).

Estimation: Bock-Aitkin EM over a fixed Gauss-Hermite quadrature grid, with
optional groups: group 0 has theta ~ N(0, 1) (this fixes the scale); every other
group has its own mean and SD, estimated alongside the items. Missing responses
(NaN) are skipped, so a person contributes only the items they answered.

Standard errors come from the observed information: a central-difference Hessian
of the marginal log-likelihood over every free parameter (items and group
moments), inverted. Standard errors for b use the delta method.

Pure numpy/scipy, the packages the repository already pins.
"""

import numpy as np
from numpy.polynomial.hermite_e import hermegauss
from scipy.optimize import minimize
from scipy.special import expit, logsumexp
from scipy.stats import norm

N_NODES = 61


def quadrature(n=N_NODES):
    """Nodes and weights for E[f(Z)], Z ~ N(0, 1)."""
    x, w = hermegauss(n)
    return x, w / w.sum()


# ---------------------------------------------------------------- item model
def cat_probs(a, d, theta):
    """P(X = k | theta) for one item. a scalar, d (K-1,) descending, theta (Q,).
    Returns (Q, K)."""
    star = expit(a * theta[:, None] + d[None, :])            # P(X >= k), k=1..K-1
    ones = np.ones((len(theta), 1))
    zeros = np.zeros((len(theta), 1))
    cum = np.hstack([ones, star, zeros])
    return np.clip(cum[:, :-1] - cum[:, 1:], 1e-300, None)


def _pack_item(a, d):
    """Unconstrained vector (a, d1, log gaps) keeping d strictly descending."""
    return np.concatenate([[a, d[0]], np.log(np.maximum(-np.diff(d), 1e-8))])


def _unpack_item(v):
    a, d1, gaps = v[0], v[1], np.exp(v[2:])
    return a, d1 - np.concatenate([[0.0], np.cumsum(gaps)])


# ---------------------------------------------------------------- the model
class GRM:
    def __init__(self, n_items, n_cats=5, n_groups=1):
        self.J, self.K, self.G = n_items, n_cats, n_groups
        self.a = np.ones(n_items)
        self.d = np.tile(np.linspace(1.5, -1.5, n_cats - 1), (n_items, 1))
        self.mu = np.zeros(n_groups)
        self.sd = np.ones(n_groups)
        self.theta, self.qw = quadrature()

    # parameter vector: items (a, d1..d4) then (mu, sd) for groups 1..G-1
    def vector(self):
        items = np.column_stack([self.a, self.d]).ravel()
        return np.concatenate([items, np.column_stack([self.mu[1:], self.sd[1:]]).ravel()])

    def set_vector(self, v):
        n = self.J * self.K
        m = v[:n].reshape(self.J, self.K)
        self.a, self.d = m[:, 0].copy(), m[:, 1:].copy()
        g = v[n:].reshape(-1, 2)
        self.mu = np.concatenate([[0.0], g[:, 0]])
        self.sd = np.concatenate([[1.0], g[:, 1]])

    def names(self):
        out = []
        for j in range(self.J):
            out += [f"a{j + 1}"] + [f"d{j + 1}_{k}" for k in range(1, self.K)]
        for g in range(1, self.G):
            out += [f"mu_g{g}", f"sd_g{g}"]
        return out

    def _log_prior(self):
        """(G, Q) log weights of each node under each group's N(mu, sd)."""
        dens = norm.logpdf(self.theta[None, :], self.mu[:, None], self.sd[:, None])
        base = np.log(self.qw) + norm.logpdf(0) - norm.logpdf(self.theta)  # undo N(0,1) weighting
        lw = dens + base[None, :]
        return lw - logsumexp(lw, axis=1, keepdims=True)

    def _item_logp(self):
        """(J, Q, K) log category probabilities at the nodes."""
        return np.log(np.stack([cat_probs(self.a[j], self.d[j], self.theta) for j in range(self.J)]))

    @staticmethod
    def _person_loglik(X, logp):
        """(N, Q) log-likelihood of each person's answered items at each node."""
        N, J = X.shape
        L = np.zeros((N, logp.shape[1]))
        for j in range(J):
            x = X[:, j]
            ok = ~np.isnan(x)
            L[ok] += logp[j][:, x[ok].astype(int)].T
        return L

    def loglik(self, X, groups):
        L = self._person_loglik(X, self._item_logp()) + self._log_prior()[groups]
        return float(logsumexp(L, axis=1).sum())

    def posterior(self, X, groups):
        L = self._person_loglik(X, self._item_logp()) + self._log_prior()[groups]
        return np.exp(L - logsumexp(L, axis=1, keepdims=True))

    # ------------------------------------------------------------ estimation
    def fit(self, X, groups=None, max_iter=2000, tol=1e-7, verbose=False):
        X = np.asarray(X, dtype=float)
        groups = np.zeros(len(X), dtype=int) if groups is None else np.asarray(groups)
        self._start(X)
        prev = -np.inf
        for it in range(max_iter):
            W = self.posterior(X, groups)                       # E-step
            for j in range(self.J):                             # M-step, items
                self._m_step_item(j, X[:, j], W)
            for g in range(1, self.G):                          # M-step, group moments
                wg = W[groups == g].sum(0)
                m = (wg * self.theta).sum() / wg.sum()
                self.mu[g] = m
                self.sd[g] = np.sqrt((wg * (self.theta - m) ** 2).sum() / wg.sum())
            ll = self.loglik(X, groups)
            if verbose and it % 25 == 0:
                print(f"  EM {it:4d}  loglik {ll:.6f}")
            if abs(ll - prev) < tol:
                break
            prev = ll
        self.iterations, self.converged, self.final_loglik = it + 1, abs(ll - prev) < tol, ll
        return self

    def _start(self, X):
        """Start values from category proportions (a = 1)."""
        for j in range(self.J):
            x = X[:, j][~np.isnan(X[:, j])]
            p_ge = np.array([(x >= k).mean() for k in range(1, self.K)])
            p_ge = np.clip(p_ge, 0.005, 0.995)
            d = np.log(p_ge / (1 - p_ge)) * 1.7
            d = np.minimum.accumulate(d) - np.arange(self.K - 1) * 1e-3
            self.a[j], self.d[j] = 1.0, d

    def _m_step_item(self, j, x, W):
        ok = ~np.isnan(x)
        r = np.stack([W[ok][x[ok] == k].sum(0) for k in range(self.K)], axis=1)  # (Q, K)

        def nll(v):
            a, d = _unpack_item(v)
            return -(r * np.log(cat_probs(a, d, self.theta))).sum()

        res = minimize(nll, _pack_item(self.a[j], self.d[j]), method="L-BFGS-B")
        self.a[j], self.d[j] = _unpack_item(res.x)

    # ------------------------------------------------------------ uncertainty
    def standard_errors(self, X, groups=None, h=1e-3):
        """Observed-information SEs for every free parameter."""
        X = np.asarray(X, dtype=float)
        groups = np.zeros(len(X), dtype=int) if groups is None else np.asarray(groups)
        v0 = self.vector()
        n = len(v0)

        def f(v):
            self.set_vector(v)
            return self.loglik(X, groups)

        H = np.zeros((n, n))
        for i in range(n):
            for k in range(i, n):
                e_i, e_k = np.eye(n)[i] * h, np.eye(n)[k] * h
                H[i, k] = H[k, i] = (
                    f(v0 + e_i + e_k) - f(v0 + e_i - e_k) - f(v0 - e_i + e_k) + f(v0 - e_i - e_k)
                ) / (4 * h * h)
        self.set_vector(v0)
        cov = np.linalg.inv(-H)
        self.cov = cov
        self.hessian_min_eig = float(np.linalg.eigvalsh(-H).min())
        return np.sqrt(np.diag(cov))

    def b_with_se(self):
        """b_jk = -d_jk / a_j and its delta-method SE. Returns (b, se_b), each (J, K-1)."""
        b = -self.d / self.a[:, None]
        se = np.zeros_like(b)
        for j in range(self.J):
            ia = j * self.K
            for k in range(self.K - 1):
                idk = ia + 1 + k
                grad = np.zeros(len(self.cov))
                grad[ia] = self.d[j, k] / self.a[j] ** 2
                grad[idk] = -1.0 / self.a[j]
                se[j, k] = np.sqrt(grad @ self.cov @ grad)
        return b, se

    # ------------------------------------------------------------ scoring, simulation
    def eap(self, X, groups=None):
        """Expected a posteriori theta and posterior SD for each person."""
        groups = np.zeros(len(X), dtype=int) if groups is None else np.asarray(groups)
        W = self.posterior(np.asarray(X, dtype=float), groups)
        m = W @ self.theta
        return m, np.sqrt(np.maximum(W @ self.theta ** 2 - m ** 2, 0))

    def simulate(self, n, rng):
        theta = rng.standard_normal(n)
        X = np.empty((n, self.J))
        for j in range(self.J):
            P = cat_probs(self.a[j], self.d[j], theta)
            u = rng.random(n)[:, None]
            X[:, j] = (u > np.cumsum(P, axis=1)).sum(1)
        return X
