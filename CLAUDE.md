# MindPath AI — project context and working agreement

## What this project is
MindPath AI: An Explainable AI System for Preliminary Screening and Self-Support in
Obsessive-Compulsive Disorder and Hoarding Disorder.

A Flutter mobile app that lets a person privately self-assess for OCD and Hoarding
Disorder. Most people delay seeking help for years, partly because they do not know
their pattern is a recognised condition and partly because of stigma. The app gives
them a private first step and an immediate self-support program.

It performs preliminary screening and self-support. It never diagnoses, never
prescribes, and never tells anyone they are fine.

Final Year Project, BS Artificial Intelligence, Department of Robotics & AI,
SZABIST University Islamabad, Fall 2026.
Supervisor: Mr. Syed Muhammad Muslim Rizvi. FYP Committee Head: Mr. Hamza Imran.

Team:
- Abdul Momin Abbasi (23108102)
- Waasay Tariq (23108147)
- Samama Zubair (23108141)

## Scope — read carefully, this changed
Two disorders only: OCD and Hoarding Disorder. BDD was in the original Short Proposal
and was dropped from Long Proposal v3.0 onward. Any file still mentioning BDD, or
still calling this a "Conversational" system, is out of date — flag it, do not copy it.
There is no chatbot in P1. The chatbot is Module 12 and lands in P2 Final.

## How the system works — four independent evidence channels
1. Questionnaire channel: the full, validated OCI-R and SI-R, scored on device
   against cut-off bands with an inconclusive zone (Module 5). No adaptation within
   an instrument: there are no published IRT parameters for the OCI-R, both scales
   are multidimensional, and the cut-offs are defined on full-scale sums. The OCD
   score is the 15-item OCI-OCD, cross-checked against the OCI-4 scored from the same
   answers. Hoarding uses the SI-R total, cross-checked against the OCI-HD.
   Adaptation happens between instruments and in follow-up instead: which
   instruments a user is given, which behavioural tasks follow, and which
   self-support content is shown. IRT stays as future work: a mechanism that can be
   demonstrated with clearly labelled uncalibrated parameters, and calibrated once
   the app has its own response data. See docs/viva/05-assessment.md.
2. Photographic channel (Hoarding only): a Vision Transformer rates a photo of the
   living space on the Clutter Image Rating scale, 1-9.
3. Linguistic channel (optional): a transformer model maps free text to symptom
   themes aligned to the OCI-R subscales.
4. Behavioural channel: four short interactive tasks silently record re-check count,
   decision latency and answer changes. Never asked of the user directly.

These feed a fusion and explanation layer. Grad-CAM shows which part of a photo drove
the clutter rating; SHAP shows which terms drove the text classification.

Abstention is a hard requirement: if confidence is low or the channels disagree, the
system returns no score and says the result is inconclusive. A confident wrong answer
is treated as more dangerous than no answer.

If crisis language appears in any free-text field, a safety pathway activates:
verified support resources are shown and report generation halts.

Output is a six-dimension Wellness Fingerprint plus a self-support program — exposure
and response prevention for OCD, structured sorting practice for Hoarding.

## Tech stack and why
- Flutter (Dart): one codebase for Android and iOS; the team has no macOS hardware,
  so this submission is Android only. A hardware constraint, not a technical one.
- Firebase Auth + Firestore + Security Rules: per-user data isolation without a
  custom backend, which a three-member team has no time to build and secure.
- Python FastAPI: serves the ML models. Heavy models do not run on the phone.
- Vision Transformer / ResNet for images, DistilBERT for text, both planned, neither
  trained yet. TF-IDF and LSTM/GRU baselines planned for comparison.
- Python data work: pandas, Pillow, ImageHash, matplotlib.

## The 12 modules — authoritative numbering
Use this numbering everywhere. Older files in this repo used a different scheme where
the dataset work was Module 3. Corrected across the repo on 10 Dec 2026; see
docs/viva/01-naming.md for the old schemes and the full change list.

| #  | Module | Phase | Owner |
|----|--------|-------|-------|
| 1  | Application Framework and Workflow Design | P1 Mid | Samama |
| 2  | Secure Authentication, Registration and Privacy Management | P1 Mid | Waasay |
| 3  | Patient Dashboard, Session Management and Accessible UI | P1 Mid | Momin |
| 4  | Disorder Dataset Acquisition, Preprocessing and Justification | P1 Final | Waasay |
| 5  | Research-Based Assessment and Puzzle Engine | P1 Final | Momin |
| 6  | Assessment Feature Extraction and Model Input Mapping | P1 Final | Samama |
| 7  | Disorder-Specific AI Screening Models | P2 Mid | Samama |
| 8  | Explainable AI and Preliminary Assessment Report | P2 Mid | Momin |
| 9  | Therapeutic Intervention and Safety Support System | P2 Mid | Waasay |
| 10 | Progress Tracking and Wellness Profile | P2 Final | Samama |
| 11 | Assessment and Therapy History Management | P2 Final | Waasay |
| 12 | AI Chatbot and Conversational Support | P2 Final | Momin |

Module ownership is still to be confirmed with the supervisor; an earlier version of
this file assigned owners differently. If you find a conflict, raise it, do not guess.

## What is already built (end of P1 Mid)
- Module 1: go_router navigation with a sign-in guard, five-tab bottom navigation,
  feature flags hiding unbuilt modules, the "Settling Ripple" design system,
  ~20 reusable widgets, accessibility checks (4.5:1 text, 3:1 icon contrast,
  minimum touch targets).
- Module 2: AuthService contract with Firebase and Mock implementations, registration
  validation, password strength meter, rejection of passwords containing the user's
  name or email, two mandatory consent checkboxes (18+, screening-not-diagnosis).
- Dataset work: complete. Details below.
- Dashboard and assessment screens: UI only, sample data, SAMPLE PREVIEW watermark
  still present in report_screen.dart and assessment_screen.dart.
- lib/scoring/ contains only .gitkeep. The scoring engine does not exist yet.
- 125 automated tests across 7 files, all passing. flutter analyze clean.

## Dataset work already done — do not redo, do not contradict
Datasets live in ml/data/, which is gitignored under the HINDER non-commercial
licence. Never commit dataset files, and never move them outside ml/data/.

Images (Hoarding), HINDER dataset, Boston University, Clutter Image Rating 1-9:
- HINDER-2018: 1,323 images. HINDER-2025: 1,800 images, 200 per CIR level.
- 1,135 of the 2018 images (86%) also appear in 2025 — a severe leakage risk.
- Caught with SHA-256 (919 exact duplicates) and pHash (223 near-duplicates).
- pHash Hamming threshold set to 8 bits: true duplicates differed by 0-6 bits,
  distinct images by 10 or more.
- Final split: test = all of HINDER-2018 (1,323); train = the 659 unique 2025 images,
  split 527 train / 132 validation. The split script aborts if any image or duplicate
  group spans both sides. Verified result: zero overlap.
- Label drift: 185 shared images (16.3%) carry a different CIR rating across versions.
- Evidence lives in ml/eda/output/ (summary.json, manifest.csv,
  near_duplicate_pairs.csv and the plots) and ml/splits/.

Text (OCD):
- Source: solomonk/reddit_mental_health_posts on Hugging Face (r/OCD plus ADHD, PTSD,
  depression and Asperger's posts), with a Zenodo Reddit Mental Health Dataset as the
  control class. SMHD was the first choice but access was never granted, and the
  Reddit API does not work from Pakistan, so nothing was scraped.
- Labels come from the subreddit a post appeared in. This is distant supervision, not
  clinical assessment.
- Cleaning: removed deleted/empty posts, links, usernames, self-report phrases,
  condition-name tokens and every variant (OCDs, OCDers, #ocdmemes, HarmOCD, OCPD,
  Asbergers), posts under 20 words (2,859), duplicates (172), and the author column.
- Why: to prevent shortcut learning, where the model spots the keyword instead of
  learning the language pattern. Verified zero residual condition tokens.
- Three corpora: 2-class primary 48,786 posts (24,393 per class); 2-class sample
  16,000 for Colab; 3-class with control 73,179.
- Known limitation: the control class comes from a different archive (Zenodo 2018-19)
  than ocd and other_condition (Hugging Face 2019-21), so a model can separate it by
  recognising the corpus rather than anything about OCD. The 2-class corpus is the
  primary one, and any 3-class result must report ocd vs other_condition separately.
- Documented in docs/DATA.md, around 1,100 lines. **docs/DATA.md is the authoritative
  source for every dataset number. If this file ever disagrees with it, DATA.md wins
  and this file is what needs correcting.**
- The original HINDER zips are kept at ml/data/_archives/ (968 MB, gitignored, not
  read by any script).

## P1 Mid panel feedback — this drives current priorities
Verbatim: the idea is fine, the modules are fine, more clarity is needed, the demo was
not good, and the document had a corrupted page, a duplicated opener, a broken table
containing HTML <br> and duplicate rows, and a duplicated section.

What went wrong in the demo: we ended by opening VS Code to show preprocessing results
from the backend. The work was real but the panel saw a code editor instead of a
product. Rule from now on: every result that matters must be visible inside the
running app. Nothing outside the app appears in a demo — no editor, no terminal, no
notebook, no CSV, no folder tree.

Also unresolved: three different project titles are in circulation, including one on
the panel's own comment sheet calling this a "Conversational" system. The title at the
top of this file is the only correct one.

## Current phase: P1 Final — Modules 4, 5 and 6
Module 4, datasets: split the text corpus with the same leakage discipline used for
images (by author or duplicate cluster, never randomly by post); run a manual
annotation subset and report Cohen's kappa; write the dataset justification; emit
assets/data/dataset_summary.json for in-app display.

Module 5, assessment and puzzle engine: encode OCI-R (18 items, six subscales) and
SI-R (23 items, three subscales) as data; build the deterministic scoring engine (the
scoring folder is empty — this is the single most important gap); route users
between instruments and follow-up adaptively (within-instrument IRT was dropped, see
docs/viva/05-assessment.md); build four instrumented behavioural tasks, each traceable to a validated
construct; persist sessions to Firestore; remove the SAMPLE PREVIEW watermark only
when the result screen shows real computed values.

Module 6, feature mapping: produce docs/specs/feature-mapping.md listing every feature
with name, source channel, type, unit, range and which model consumes it — or that
none does, and why. Define missing-channel behaviour and the abstention rule as
numbers. The specification is the deliverable and must not wait for a trained model.
This module answers the supervisor's own objection: a model trained on Reddit text
cannot be run on puzzle timings unless something maps between them.

## How I want you to work

1. Before writing code for a task, state in plain language: what you are about to
   build, why it is needed, and which module it belongs to. Wait for my go-ahead on
   anything that changes more than three files.

2. After each meaningful step, append an entry to docs/viva/<module>.md with these
   headings, written for someone who has to defend it out loud in a viva:
   - What was built
   - Why it was built this way
   - Alternatives considered and why they were rejected
   - Any model, algorithm or library used, and why that one
   - Numbers a panel might ask for
   - The hardest question a panel could ask about this, and the honest answer
   Write it in simple English. Assume the reader is explaining it to a sceptical
   examiner who will interrupt.

3. Never overstate. If a model is not trained, say it is not trained. If a figure is
   an estimate, label it. If something is a placeholder, mark it in the code and in
   the notes.

4. Every result that matters must be visible inside the running app. Do not finish a
   task by printing to the terminal or writing a CSV only a developer can open.

5. Keep docs/viva/numbers.md: one table of every figure we might be asked about, with
   the command or file that reproduces it.

6. Tests are part of done. Keep flutter analyze clean and all tests passing. Report
   the test count after each task.

7. Commit after each completed task, with a message naming the module. Never commit
   anything under ml/data/.

## Things that are NOT true yet — never claim otherwise
- No model has been trained. Training is Increment 2.
- Text labels are distant supervision, not clinical assessment.
- The text corpus has no train/test split yet.
- Cohen's kappa has not been computed.
- No real OCI-R or SI-R result may be shown yet. The scoring engine exists
  (lib/scoring/), but no item text has been entered, and the structure and cut-offs
  are not yet checked against the papers, so evidenceChecked is false for every
  real result.
- There is no IRT adaptive engine, and none is planned within an instrument.
- Therapy, Progress, History and Chat screens are hidden behind feature flags.
