# Numbers a panel might ask for

One table of every figure in the viva notes, with the command or file that reproduces
it. Commands run from the repository root. Dataset commands need the datasets in
`ml/data/` (git-ignored; see `docs/DATA.md` to rebuild).

Last checked: 10 Dec 2026. Each figure below was reproduced on that date unless the
"Status" column says otherwise.

**Status** says how far a figure can be trusted:

| Status | Meaning |
|---|---|
| reproduced | Re-run on the date above and matched |
| from source | Read from the named paper or file |
| unverified | Recorded, but not yet checked against its original paper |

---

## Hoarding image data (HINDER), Module 4

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| HINDER-2025 images | 1,800 (200 per CIR level 1–9) | `python ml/eda/hinder_eda.py`, then `ml/eda/output/summary.json` → `sets.hinder-2025` | reproduced, byte-identical |
| HINDER-2018 images | 1,323 (97 to 225 per level) | same, `sets.hinder-2018` | reproduced |
| HINDER-2018 photos also in HINDER-2025, by photo ID | 1,135 | `summary.json` → `hinder_2018_vs_2025.photo_ids_shared` | reproduced |
| …by image content | 1,142 (919 identical files + 223 re-encoded) | `summary.json` → `hinder_2018_vs_2025.by_status` | reproduced |
| 2018 images matching a 2025 image under a different ID | 7 (1,142 − 1,135) | as above; explained in `docs/DATA.md:342` | reproduced |
| Near-duplicate threshold | pHash Hamming distance 8 bits | `summary.json` → `near_duplicate_threshold` | reproduced |
| Closest train–test pair after the split | 10 bits | `python ml/scripts/make_hinder_split.py --out <scratch file>` (printed) | reproduced |
| Train / test split | 659 train, 1,323 test | `ml/splits/hinder_split.csv`, column `split` | reproduced, byte-identical |
| Train / validation split | 527 train, 132 validation | `ml/splits/hinder_train_val_split.csv` | reproduced |
| Shared photos with a different CIR rating in 2025 | 185 (16.3%) | `make_hinder_split.py` (printed); `summary.json` → `shared_photos_cir_change_2025_minus_2018` | reproduced |

## OCD text data, Module 4

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| r/OCD posts after removing the author column | 42,826 | `python ml/scripts/download_extras.py` (printed) | reproduced |
| Posts dropped as under 20 words | 2,859 | `python ml/scripts/prepare_ocd_corpus.py --out-dir <scratch dir>` (printed) | reproduced |
| Duplicate posts dropped | 172 | same | reproduced |
| 2-class corpus (primary) | 48,786 posts, 24,393 per class | same → `ocd_corpus_2class.csv` | reproduced, byte-identical |
| 2-class sample (Colab) | 16,000 posts, 8,000 per class | same → `ocd_corpus_2class_sample.csv` | reproduced, byte-identical |
| 3-class corpus (with control) | 73,179 posts, 24,393 per class | same → `ocd_corpus_3class.csv` | reproduced, byte-identical |
| Condition labels left after cleaning | 0 | same; the script stops with an error if any remain | reproduced |
| Text train / test split | **does not exist yet** | — | — |

## Questionnaires (OCI-R, SI-R), Module 5

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| OCI-R items and subscales | 18 items, 6 subscales × 3 | `assets/instruments/oci_r.json`; `test/instrument_bank_test.dart` | count confirmed by the team; subscale membership **unverified** |
| OCI-R score ranges | total 0–72; OCI-OCD 0–60; OCI-HD and each subscale 0–12 | `Instrument.maxScore`; tested | reproduced |
| OCD screening score | 15-item OCI-OCD (team decision, 10 Dec 2026) | `oci_r.json` → `primaryScore` | — |
| OCI-OCD band | negative ≤ 11, inconclusive 12, positive ≥ 13 | `oci_r.json`; tested | from source (Wootton et al., 2015), **unverified** |
| OCI-HD band (cross-check only) | negative ≤ 5, inconclusive 6, positive ≥ 7 | `oci_r.json`; tested | from source (Wootton et al., 2015), **unverified** |
| OCI-OCD accuracy at 12 | sensitivity .82, specificity .83, AUC .91 | Wootton et al. (2015), PMC4530108 | from source |
| OCI-HD accuracy at 6 | sensitivity .92, specificity .93, AUC .97 | same | from source |
| Original 18-item OCI-R cut-off (not used) | 21 | Foa et al. (2002), as quoted by Wootton et al. (2015) | from source |
| OCI-4 band (cross-check on the OCI-OCD) | negative ≤ 3, positive ≥ 4 (no inconclusive zone: stated "at or above") | `oci_r.json`; tested | from source (Abramovitch et al., 2021), **unverified** |
| OCI-4 accuracy at 4 | sensitivity .75; specificity .84 (vs non-clinical), .71 (vs anxiety disorders); AUC .86 / .76 | Abramovitch et al. (2021), full text | from source |
| Items asked for OCD | 18, always (no triage gate) | team decision, 10 Dec 2026 | — |
| SI-R items and subscales | 23: Clutter 9, Difficulty Discarding 7, Acquisition 7 | `assets/instruments/si_r.json`; tested | trial protocols, **unverified** against the paper |
| SI-R score ranges | total 0–92; Clutter 0–36; others 0–28 | `Instrument.maxScore`; tested | reproduced |
| SI-R reverse-scored items | 2 (Acquisition), 4 (Difficulty Discarding) | `si_r.json`; tested | trial protocols, **unverified** |
| SI-R total band | negative ≤ 38, inconclusive 39–41, positive ≥ 42 | `si_r.json`; tested | derived from 2 sources, **unverified** |
| SI-R Clutter band | ≤ 16 / 17 / ≥ 18 | same | derived from 2 papers (IOCDF sheet excluded), **unverified** |
| SI-R Difficulty Discarding band | ≤ 12 / 13–14 / ≥ 15 | same | derived from 2 papers (IOCDF sheet excluded), **unverified** |
| SI-R Acquisition band | ≤ 8 / 9–11 / ≥ 12 | same | derived from 2 papers (IOCDF sheet excluded), **unverified** |
| SI-R cut-off sources excluded | IOCDF sheet (all 3 subscale values): not a primary source | `si_r.json` → `excluded` | team decision, 10 Dec 2026 |
| SI-R cut-off values dropped for having no source | 40 and 42 | team decision, 10 Dec 2026 | — |
| SI-R cut-off in widest use | 41, traced to an unpublished analysis in Tolin et al. (2011) | Kellman-McFarlane et al. (2019), PMC7294600 | from source |
| Accuracy at 41 in that study | sensitivity 91.3%, specificity 82.8% | same, Table 2 | from source |
| Same study's own recommended cut-off | ≥ 39 overall; 43 under age 40, 33 over age 60 | same | from source |
| Item texts entered | 0 of 41 | `assets/instruments/*.text.json` | reproduced |
| SI-R total for all-zero / all-4 answers | 8 / 84 (items 2 and 4 reversed) | `test/scoring_test.dart` | reproduced |
| Real results currently presentable | 0 (`evidenceChecked` is false for all) | `test/scoring_test.dart` | reproduced |

## OCI-R IRT calibration (demonstration only), Module 5

Never used for a screening result. Datasets: Scholl et al. (2022), PLOS Biology, CC BY 4.0; Henstridge et al., doi:10.7488/ds/7661, CC BY 4.0.

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| Calibration sample | 1,185 (Scholl 795, Edinburgh 390) | `python ml/irt/fetch.py && python ml/irt/calibrate.py` | reproduced (two identical runs) |
| Discriminations a / boundaries b | a 0.91–2.36; b −1.58 to 4.36 | `ml/irt/output/oci_r_grm_parameters.json` | reproduced |
| Rarest item-category cell | 33 responses (item 10, "extremely"); median cell 211 | `oci_r_calibration_diagnostics.json` → `category_counts` | reproduced |
| Parameter recovery, 100 × n = 1,185 | a RMSE median 0.09 (max 0.16); b RMSE median 0.08 (max 0.35, item 1 top boundary) | same → `recovery` | reproduced |
| Marginal reliability | 0.915 (upper bound) | same → `fit` | reproduced |
| Edinburgh group vs Scholl | mean +0.52 (SE 0.07), SD 1.06 | same → `fit` | reproduced |
| Local dependence, Q3 | same-subscale mean 0.31 vs cross-subscale −0.09; 15 of 18 same-subscale pairs flagged | same → `local_dependence` | reproduced |
| Item misfit (S-X2, p < .01) | none; largest RMSEA 0.017 | same → `item_fit` | reproduced |
| OCI-R subscale key vs real data (pooled) | 18 of 18 (item-rest), 18 of 18 (factor analysis) | same → `key_check` | reproduced |
| Mendeley robustness check (n = 5,062, not pooled) | a r = .88, b r = .98 | `python ml/irt/robustness_mendeley.py` | reproduced |

## Repository and naming

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| Outdated module numbering schemes found | 2 (plus the authoritative one) | `docs/viva/01-naming.md` | — |
| Module references renumbered | 27 in 11 files | `git show 803f918 -- lib docs ml` | reproduced |
| Module references still using an old number | 0 | `grep -rniE "modules? [0-9]+" lib docs ml`, compared with the list in `CLAUDE.md` | reproduced |
| Dataset files tracked by git | 0 | `git ls-files ml/data \| wc -l` | reproduced |

## Tests

| Figure | Value | Reproduce with | Status |
|---|---|---|---|
| Automated tests | 198, all passing | `flutter test` | reproduced |
| …of which item-bank tests | 42 | `flutter test test/instrument_bank_test.dart` | reproduced |
| …of which scoring-engine tests | 20 | `flutter test test/scoring_test.dart` | reproduced |
| Deliberate bugs caught by the scoring tests | 2 of 2 (no reverse scoring; a boundary moved by one) | mutate `lib/scoring/scoring.dart`, run the tests, restore | reproduced |
| Static analysis issues | 0 | `flutter analyze` | reproduced |

Update this file whenever a figure changes, in the same commit as the change.
