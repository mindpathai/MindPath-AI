# 00 — Repository map and reconciliation with CLAUDE.md

Written 2026-12-10 at the start of P1 Final, by reading the repository and running the
tools, not by trusting any document. Nothing in the code was changed to produce this.

Commands behind the figures: `flutter analyze`, `flutter test --reporter expanded`,
`git status`, `git rev-list --count HEAD`, `find`/`wc -l` over each folder, and a
`grep` for module numbers, `SAMPLE PREVIEW`, BDD and "Conversational".

---

## 1. Repository map

Line counts are lines of source, not counting generated or build files.

| Folder | What is in it | Module it serves | Size |
|---|---|---|---|
| `lib/` | The Flutter app. `main.dart`, `app.dart`, `features.dart` (feature flags), `firebase_options.dart`. | 1, 2, 3 | 49 files, ~5,000 lines |
| `lib/routes/` | `app_router.dart`: go_router with the sign-in guard and the five-branch shell. | 1 | 1 file, 141 lines |
| `lib/screens/` | 15 screens. Real: welcome, login, register, forgot password, profile, safety, home. Sample data only: assessment ("Keep or let go"), report. "Coming soon" stubs: therapy, progress, history, chat (13–16 lines each). | 1, 2, 3 (placeholders for 5, 8, 9–12) | 15 files, ~2,100 lines |
| `lib/services/` | `AuthService` contract, Firebase and Mock implementations, `validators.dart`, `login_throttle.dart`, `auth_scope.dart`. Also a leftover `.gitkeep`. | 2 | 6 files, ~650 lines |
| `lib/theme/` | Colours, tokens, typography, theme ("Settling Ripple"). | 1 | 4 files, ~390 lines |
| `lib/widgets/` | 17 files holding 34 widget classes (buttons, cards, text field, nav bar, arc chart, mood strip, icons). | 1, 3 | 17 files, ~2,400 lines |
| `lib/models/` | `disorders.dart`: the two supported disorders (Hoarding, OCD). | 3 | 1 file |
| `lib/scoring/` | **Only `.gitkeep`.** | 5 (not started) | 0 lines |
| `lib/utils/` | `date_text.dart`. | 3 | 1 file |
| `test/` | 7 test files: auth, contrast, edge cases, hardening, navigation, validators, widget. | 1, 2, 3 | 7 files, ~1,290 lines |
| `ml/eda/` | `hinder_eda.py` and its committed output: `summary.json`, `manifest.csv` (3,123 rows), `near_duplicate_pairs.csv`, 5 plots. | 4 | 1 script + 8 outputs |
| `ml/scripts/` | `download_datasets.py` (Zenodo), `download_extras.py` (Hugging Face, Kaggle), `prepare_ocd_corpus.py`, `make_hinder_split.py`, `make_hinder_val_split.py`. | 4 | 5 scripts, ~1,140 lines |
| `ml/splits/` | `hinder_split.csv` (1,982 rows) and `hinder_train_val_split.csv` (659 rows). Committed: they hold file paths and hashes, not images. | 4 | 2 files |
| `ml/data/` | Datasets. Git-ignored. See section 2. | 4 | ~2.7 GB on disk |
| `ml/requirements.txt` | Pinned Python packages: pandas, huggingface_hub, kaggle, python-dotenv, Pillow, numpy, matplotlib, ImageHash. | 4 | 8 lines |
| `docs/` | `DATA.md` (1,101 lines), `ARCHITECTURE.md`, `API-CONTRACT.md`, `DATABASE-SCHEMA.md`, `mindpath-screens.html` (design mock-ups). | 4, plus design for 1–3 | 5 files, ~2,360 lines |
| `backend/` | **Only `.gitkeep`.** The FastAPI service does not exist yet. | 7, 8 (planned) | empty |
| `assets/` | Two bundled font families with their OFL licences, the app logo (SVG and PNG). No `assets/data/` yet. | 1 | 9 files |
| `android/` | Android project. Gradle applies the Google Services plugin. | 1, 2 | 22 files |
| `ios/`, `macos/`, `windows/`, `web/` | Flutter platform scaffolding. Not a submission target (Android only). | — | generated |
| `.impeccable/` | `design.json`: design-system tokens from the design tool. | 1 | 1 file |
| Root files | `CLAUDE.md`, `PRODUCT.md`, `DESIGN.md` (28 KB), `README.md`, `firebase.json`, `firestore.rules`, `pubspec.yaml`, `analysis_options.yaml`. | — | — |
| `build/`, `.dart_tool/` | Build output, git-ignored. | — | ~95 MB |

---

## 2. Reconciliation: CLAUDE.md against the code

| CLAUDE.md says | The code actually shows | Agree or conflict |
|---|---|---|
| Authoritative numbering: 5 = assessment engine, 8 = XAI and report, 9 = therapy and safety, 10 = progress, 11 = history, 12 = chatbot. Older files used a different scheme. | **Every** module reference in the repo uses the old scheme. `lib/features.dart`: assessment engine "Module 4", report export "Module 9", therapy "Module 10", progress "Module 11", history and chatbot "Module 11". The same in `home_shell.dart`, `home_screen.dart`, `report_screen.dart`, `assessment_screen.dart`, `dashboard_cards.dart`, `docs/ARCHITECTURE.md` (image model 5/7, text model 6/8, XAI 9), `docs/DATA.md` ("Modules 5 and 7"), `docs/DATABASE-SCHEMA.md`, `docs/API-CONTRACT.md`. `ml/scripts/download_datasets.py` uses a third scheme ("Module 5: OCD Linguistic", "Module 9: crisis class"). No file uses the new numbering. | **Conflict, as CLAUDE.md predicts.** The correction it says is "being made" has not started: 0 of ~20 references are updated. |
| `lib/scoring/` contains only `.gitkeep`; the scoring engine does not exist. | `lib/scoring/` holds only `.gitkeep` (0 bytes). No OCI-R or SI-R item, score, cut-off or subscale exists anywhere in `lib/`. | **Agree.** |
| 125 automated tests across 7 files, all passing. | `flutter test` ran on 2026-12-10: **125 passed, 0 failed, 0 skipped**, across 7 files. Per file: contrast 35, validators 22, widget 20, hardening 18, navigation 13, edge cases 12, auth 5. | **Agree.** |
| `flutter analyze` clean. | `flutter analyze`: "No issues found!" (Flutter 3.47.8, stable). | **Agree.** |
| SAMPLE PREVIEW watermark still present in `report_screen.dart` and `assessment_screen.dart`. | Present: `report_screen.dart:77` and `assessment_screen.dart:76`. Two tests assert it (`widget_test.dart:158`, `:163`), so removing it will need those tests changed. | **Agree.** |
| Datasets live in `ml/data/`, git-ignored. | `.gitignore:57` is `ml/data/`; `git ls-files ml/data` returns 0 files. | **Agree.** |
| HINDER-2018: 1,323 images; HINDER-2025: 1,800, 200 per level. | On disk: 1,323 and 1,800 (200 × 9). Re-running `hinder_eda.py` today reproduced `summary.json`, `manifest.csv` and `near_duplicate_pairs.csv` byte for byte. | **Agree.** |
| Final split: test 1,323, train 659, split 527 / 132; zero overlap. | `ml/splits/hinder_split.csv`: 1,323 test, 659 train. `hinder_train_val_split.csv`: 527 train, 132 val. Re-running `make_hinder_split.py` today reproduced the file byte for byte; its check reports the closest train–test pair at 10 pHash bits, above the threshold of 8. | **Agree.** |
| Three OCD corpora in `ml/data/` (48,786 / 16,000 / 73,179). DATA.md lists them as present. | **Not on disk.** The `ocd_corpus_*.csv` files were lost and not restored. A test rebuild into a scratch folder today gave exactly 48,786 / 16,000 / 73,179, so `python ml/scripts/prepare_ocd_corpus.py` restores them. | **Conflict (disk state, not the method).** |
| DATA.md: `ml/data/reddit_mental_health/` holds 11 CSVs, "11 of 11". | 10 on disk. **`suicidewatch_pre_features_tfidf_256.csv` is missing.** It is the crisis class in `download_datasets.py`; the OCD corpora do not use it, but a crisis-language detector would. | **Conflict.** |
| DATA.md inventory: extras folders (`reddit-mental-health-dataset`, 442 CSVs, 3.3 GB; four Kaggle sets; `ml/data/roboflow/`, 100 images). | None of these are on disk. Only `extras/reddit_mental_health_posts/` and `extras/Mental-Health_Text-Classification_Dataset/` exist (re-downloaded today). No script reads the missing ones. | **Conflict**, low impact. |
| 1,135 shared photos; 919 exact duplicates (SHA-256); 223 near-duplicates (pHash). | `summary.json` → `hinder_2018_vs_2025`: `photo_ids_shared` 1135, `by_status` "identical file in 2025" 919, "same photo, re-encoded, in 2025" 223. Note: 919 + 223 = 1,142, seven more than 1,135. 1,135 counts matches by photo ID, 1,142 by image content: 7 HINDER-2018 images match a 2025 image under a *different* ID (documented at `DATA.md:342`). By content the overlap is 1,142 of 1,323 (86.3%). Be ready to explain which count you quote. | **Agree**, with that nuance. |
| Verified zero residual condition tokens. | `prepare_ocd_corpus.py:314–321` scans every output corpus and exits with an error if any condition label survives. The rebuild today passed it. | **Agree.** |
| Text corpus has no train/test split yet. | No text split file exists in `ml/splits/` or anywhere else. | **Agree.** |
| Module 4 asks for a text split "by author or duplicate cluster". | The corpora deliberately **drop the author column** (`prepare_ocd_corpus.py`, privacy). An author-grouped split is impossible from the corpus files alone. It needs a join back to the raw files on `id`, ideally keeping only a hashed author key. | **Tension** the plan does not mention. |
| Therapy, Progress, History and Chat are hidden behind feature flags. | `lib/features.dart`: `therapy`, `progress`, `historyAndChat`, `assessmentEngine` and `reportExport` are all `false`. The tab bar shows Home, Questions, You. | **Agree.** |
| Module 2: two consent checkboxes; passwords may not contain name or email. | `register_screen.dart` has both checkboxes; `firestore.rules` rejects a profile unless `isAdult` and `understandsScreeningNotDiagnosis` are both `true`; `validators.dart:146–172` rejects passwords containing the name or email. | **Agree.** |
| Module 1: 4.5:1 text, 3:1 icon contrast, minimum touch targets checked. | `contrast_test.dart` tests both ratios; `hardening_test.dart:118` uses `androidTapTargetGuideline`. | **Agree.** |
| "~20 reusable widgets". | 34 widget classes across 17 files in `lib/widgets/`. | Minor difference; CLAUDE.md undercounts. |
| No BDD anywhere; no "Conversational" title. | `grep` finds neither in code or docs (outside CLAUDE.md itself). | **Agree.** |
| SMHD access "was never granted" (closed). | `docs/DATA.md:20–24` and `PRODUCT.md` still say access is "requested and not yet granted" / "depends on SMHD access (requested)". | **Conflict.** By CLAUDE.md's own rule DATA.md wins on numbers, but this is status, not a number. The team should decide which is true and fix the other. |
| Module owners: 1 Samama, 2 Waasay, 3 Momin, 4 Waasay, … | The **committed** CLAUDE.md (HEAD) says Samama owns Hoarding AI, Waasay owns OCD AI, Momin owns datasets and explainability. `README.md` names only "Abdul Momin Abbasi (OG)" as developer. All 8 commits are authored "MindPath AI <mindpath.ai@gmail.com>", so git cannot say who built what. | **Conflict.** CLAUDE.md flags this itself. Needs the supervisor's confirmation. |

---

## 3. In the repo but not mentioned in CLAUDE.md

1. **The Android app will not build on this machine as it stands.**
   `android/app/build.gradle.kts` applies `com.google.gms.google-services`, but
   `android/app/google-services.json` is missing. It is git-ignored (`.gitignore:64`), so
   it did not come back with the repository. Download it again from the Firebase
   console (project `mindpath-ai-90ebe`) before any demo. Not yet verified with a
   build; this is what the Gradle plugin requires.
2. **The report screen's copy claims more than exists.** Under the SAMPLE PREVIEW label,
   `report_screen.dart:121–124` says the result is "AI-assisted preliminary screening,
   based on your answers and the OCI-R scoring bands". There is no AI and no OCI-R
   scoring yet. Also, the screen is reached from the hoarding "Keep or let go" task but
   shows an OCD-style result ("Checking and doubt stand out most"). A panel member who
   taps through will see a hoarding task produce an OCD result.
3. **No questionnaire exists in the UI.** The "Questions" tab is the "Keep or let go"
   behavioural task with one sample item. There is no OCI-R or SI-R screen.
4. **Hard-coded crisis numbers.** `safety_screen.dart` lists 1122, 15, Edhi 115 and
   Umang 0311 7786264, with the comment "Check them again before each release".
   `PRODUCT.md` says "verified Pakistani helplines are not confirmed yet and must not be
   invented". Someone needs to verify these numbers and record the date.
5. **A login throttle** (`lib/services/login_throttle.dart`) and an SOS chip that
   reaches the Safety screen without signing in. Both are real Module 2/9 work that
   CLAUDE.md does not list.
6. **Design-system documents**: `DESIGN.md`, `PRODUCT.md`, `.impeccable/design.json`,
   `docs/mindpath-screens.html`. These are the source of the "Settling Ripple" design.
7. **Contract documents for unbuilt parts**: `docs/API-CONTRACT.md` (FastAPI endpoints)
   and `docs/DATABASE-SCHEMA.md` (Firestore layout). `firestore.rules` already allows
   any sub-collection under `users/{uid}`, so assessment sessions can be saved without
   a rules change.
8. **`README.md` is off-message for a public repository.** It uses a fourth title
   ("AI-Powered Mental Health Screening & Therapy Guidance Mobile Application"), talks
   about "different mental health disorders" without naming OCD and Hoarding, credits
   one team member, and its project-structure tree omits `ml/`, `docs/` and `backend/`.
   The app itself is labelled `mindpath_ai` (Android label, web title) and
   `pubspec.yaml`'s description is "FyP".
9. **`firebase_options.dart` is committed with the Firebase web API key.** That is
   normal for Firebase client apps, since the key is not a secret and `firestore.rules`
   does the protecting. On a public repo it is still worth restricting the key to the
   Android app in the Google Cloud console.
10. **The committed CLAUDE.md is the old one.** The new CLAUDE.md is only in the working
    copy, so the public repository still shows the old owners and old module plan.
11. **`ml/data/_archives/`** holds the two original HINDER zips (968 MB). CLAUDE.md now
    mentions it. **`ml/data/extras/Mental-Health_Text-Classification_Dataset/`** came
    back with `download_extras.py` but is not used by any script.
12. `lib/services/.gitkeep` is a leftover from before the folder had files. Harmless.

---

## 4. Claims in CLAUDE.md with no evidence in the repo

These may be true; the repository alone does not show them.

- **"pHash threshold set to 8 bits: true duplicates differed by 0–6 bits, distinct
  images by 10 or more."** The threshold of 8 is in the code and the closest train–test
  pair is 10 bits. The claim that *true* duplicates were 0–6 bits rests on visual
  checking (`images_check_pairs.png`), which is git-ignored and not on disk. Re-running
  `hinder_eda.py` regenerates it.
- **"Reddit API does not work from Pakistan."** Stated in CLAUDE.md and in
  `download_extras.py`'s docstring, with no test or log behind it. It is a fair reason,
  but a panel may ask for evidence.
- **Module ownership.** Nothing in git (single shared author) or the code supports
  either version of the ownership table.
- **The four-channel architecture, IRT, fusion, abstention, Wellness Fingerprint,
  Grad-CAM, SHAP, crisis-language detection.** All are plans. None has any code yet,
  and CLAUDE.md does present them as the design, not as built. They just should not
  be described as built in a viva.

---

## 5. Git state

| Item | Value |
|---|---|
| Branch | `main`, tracking `origin/main` (`github.com/mindpathai/MindPath-AI`, public) |
| Commits | 8, from 2026-10-29 to 2026-11-11, all authored "MindPath AI" |
| Latest commit | `c5fc5c8` Update project README |
| Modified, real content | `CLAUDE.md` (the new version, +215 / −45 lines, uncommitted) |
| Modified, line endings only | `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.{cc,h}`, `windows/flutter/generated_plugins.cmake`. `git diff --ignore-cr-at-eol` shows no change. |
| Untracked | `.vscode/settings.json` (one absolute path to `windows/`; machine-specific, should not be committed); `docs/viva/` (this file) |
| Dataset files tracked | 0 |

Three of the eight commit messages are "read.md file updated", "… again", "… AGAIN AND
AGAIN". If a panel reads the history, that will not look professional. It can only
be fixed by rewriting public history, which is not recommended; better commit
messages from now on are enough.

---

## Recovery, 10 Dec 2026

**What happened.** The project was lost from the local machine and restored from
GitHub (`github.com/mindpathai/MindPath-AI`). The datasets are git-ignored and so were
not on GitHub; they were restored separately into `ml/data/`, in the layout the
scripts require (`hinder-2018/`, `hinder-2025/`, `reddit_mental_health/`,
`extras/reddit_mental_health_posts/`). The Hugging Face corpus was fetched again with
`ml/scripts/download_extras.py`.

**What was verified, and how.**

| Check | Result | How |
|---|---|---|
| HINDER analysis reproduces | `summary.json`, `manifest.csv` and `near_duplicate_pairs.csv` **byte-identical** to the committed files: 1,800 HINDER-2025 images (200 per CIR level), 1,323 HINDER-2018, threshold 8 | `python ml/eda/hinder_eda.py --out <scratch>`, then `cmp` against `ml/eda/output/` |
| HINDER split reproduces | `hinder_split.csv` byte-identical (1,323 test / 659 train) | `python ml/scripts/make_hinder_split.py --out <scratch>`, then `cmp` |
| OCD corpora reproduce | 48,786 (2-class) / 16,000 (sample) / 73,179 (3-class), 24,393 per class, matching `docs/DATA.md`. The copies now in `ml/data/` are byte-identical to an independent rebuild. | `python ml/scripts/prepare_ocd_corpus.py`; label counts read back with pandas |
| Firebase config restored | `android/app/google-services.json` re-downloaded from Firebase project `mindpath-ai-90ebe`; `project_id` in the file confirmed. Git-ignored, not committed. | `git check-ignore -v android/app/google-services.json` |
| Tests | `flutter test`: 125 passed, 0 failed, 0 skipped, across 7 files | `flutter test --reporter json` |
| Static analysis | `flutter analyze`: no issues | `flutter analyze` |
| Runs on a phone | The app runs on a physical Android device (Samsung SM A075F, Android 17). **Reported by the team**; the device was seen by `flutter devices`, but the run itself was not repeated while writing this note. | `flutter run -d <device>` |

**Changed since the snapshot above.**

- The OCD corpora and `google-services.json` are back. The "not on disk" corpus row
  and point 1 of section 3 no longer apply.
- `.gitignore` now also covers `android/build/` and `.env.*` variants. The Gradle
  report `android/build/reports/problems/problems-report.html`, tracked since the
  initial commit, is no longer tracked (commit `3a9f0b9`). It stays in public history,
  and contains no local paths or keys.
- The new `CLAUDE.md` and this file are committed and pushed (`e3c9e35`, `dacf54e`).
- Commits from this machine use the repository-local identity
  "MindPath AI <mindpath.ai@gmail.com>", the same as the earlier history.

**Still outstanding.**

1. **`ml/data/reddit_mental_health/suicidewatch_pre_features_tfidf_256.csv` is
   missing.** It is the crisis class in `ml/scripts/download_datasets.py`. The OCD
   corpora do not use it, so nothing above is affected, but any crisis-language work
   will need it. `docs/DATA.md` still says "11 of 11".
2. **Module renumbering.** Every module reference in code and docs still uses the old
   scheme (see section 2); none matches the authoritative table in `CLAUDE.md`.
