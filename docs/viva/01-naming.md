# 01 — Module numbering and project title

Written 10 Dec 2026, at the start of P1 Final. The change itself is commit `803f918`
("Use the authoritative module numbering and project title everywhere"); the About
screen that shows the title and team in the app is commit `b14c71b`.

## Why this note exists

At P1 Mid the panel said the idea and modules were fine but "more clarity is needed".
One concrete cause was naming: the repository used older module numbers that did not
match the approved Long Proposal, and several different project titles were in
circulation. If a panel member asks "why did Module 4 become Module 5?", this note is
the answer.

---

## What was built

No feature. Every module number and every project name in the repository was brought
into line with one source: the approved Long Proposal. In the app, the visible changes
are:

- the sign-in screens say "MindPath AI", where they used to say "MindPath";
- the name under the launcher icon is "MindPath AI", where it used to be "mindpath_ai";
- a new About screen shows the full title, the team and the phase.

## The schemes that existed

**Module numbering: two outdated schemes, plus the correct one.**

| | Scheme A: P1 Mid working plan | Scheme B: `download_datasets.py` only | Authoritative: approved Long Proposal |
|---|---|---|---|
| Where it lived | The old `CLAUDE.md` (before commit `e3c9e35`), and from there every code comment and doc | Comment banners in one script | `CLAUDE.md` from `e3c9e35`; now everywhere |
| 1 | App framework, navigation, design system | — | Application Framework and Workflow Design |
| 2 | Auth, registration, privacy consent | — | Secure Authentication, Registration and Privacy Management |
| 3 | Dataset acquisition, curation, EDA | — | Patient Dashboard, Session Management and Accessible UI |
| 4 | Dashboard, assessment engine, OCI-R / SI-R | — | Disorder Dataset Acquisition, Preprocessing and Justification |
| 5 | Hoarding image preprocessing + baseline CNN | OCD Linguistic | Research-Based Assessment and Puzzle Engine |
| 6 | OCD text preprocessing + baseline classifier | — | Assessment Feature Extraction and Model Input Mapping |
| 7 | Hoarding deep model (ViT) | — | Disorder-Specific AI Screening Models |
| 8 | OCD transformer model | — | Explainable AI and Preliminary Assessment Report |
| 9 | Explainable AI, inference service, report | Crisis class | Therapeutic Intervention and Safety Support System |
| 10 | Therapy programs | — | Progress Tracking and Wellness Profile |
| 11 | Progress tracking, history, chatbot | — | Assessment and Therapy History Management |
| 12 | Integration, deployment, testing | — | AI Chatbot and Conversational Support |

Scheme B is defined nowhere else in the repository; only its numbers 5 and 9 were
ever used.

**Project title: one correct version and several stray ones.**

| Where | It said |
|---|---|
| `README.md` | "AI-Powered Mental Health Screening & Therapy Guidance Mobile Application" |
| Panel's P1 Mid comment sheet (not in the repo) | A title calling this a "Conversational" system |
| `pubspec.yaml`, web metadata | "FyP" |
| Android launcher label, web title, iOS bundle name | "mindpath_ai" / "Mindpath Ai" |
| Sign-in brand header | "MindPath" |
| `CLAUDE.md` (new) | **MindPath AI: An Explainable AI System for Preliminary Screening and Self-Support in Obsessive-Compulsive Disorder and Hoarding Disorder** |

## Which one won, and why

**The Long Proposal's numbering and title won**, for one reason: it is the approved
document the panel marks against. Every other scheme was a working copy that had
drifted from it.

The two lists are not just ordered differently. They divide the work differently:

- **Scheme A splits by technique.** Each model appears twice, once as a baseline
  (5, 6) and once as a deep model (7, 8). The Long Proposal treats both disorders'
  models as one deliverable (7).
- **The Long Proposal has modules Scheme A lacked:** Feature Extraction and Model
  Input Mapping (6), Safety Support as part of Module 9, the Wellness Profile (10),
  and History and Chatbot as separate modules (11, 12).
- **Scheme A had a module the Long Proposal does not:** "Integration, deployment,
  testing". In the authoritative plan, testing is part of every module's definition
  of done, not a module of its own.

So a direct "old number to new number" table does not exist for every module. Each
reference was mapped by **what the code or document was talking about**, not by its
old number.

## What changed

**Module references: 27 renumbered in 11 files, all in comments or documentation.**
No flag, route, identifier or behaviour changed.

| Area | Files | Examples |
|---|---|---|
| `lib/` | `features.dart`, `assessment_screen.dart`, `home_screen.dart`, `home_shell.dart`, `report_screen.dart`, `dashboard_cards.dart` (13 references) | assessment engine 4 → 5; report export 9 → 8; therapy 10 → 9; progress 11 → 10; history and chatbot 11 → 11 and 12 |
| `docs/` | `API-CONTRACT.md`, `ARCHITECTURE.md`, `DATA.md`, `DATABASE-SCHEMA.md` (11 references) | "Modules 7 to 9" → "Modules 7 and 8"; image model "Modules 5 and 7" → "Module 7"; one combined line "progress, history, chatbot – Module 11" split into 10, 11 and 12 |
| `ml/` | `scripts/download_datasets.py` (3 banners) | "Module 5: OCD Linguistic" → "Module 4 data for the OCD text model (Module 7)" |
| `CLAUDE.md` | 1 sentence | "being corrected" → "corrected on 10 Dec 2026" |

**Names: the exact title or "MindPath AI" now appears everywhere a name is shown.**
That covers `README.md` (rewritten for the two-disorder scope, with all three members,
their registration numbers and the supervisor), `pubspec.yaml`, the Android label, the
iOS display name, the web title and manifest, the sign-in brand header, and the About
screen. The screening note now says "self-support" rather than "self-help", to match
the title. In the app, the title, team, supervisor and phase are written in one place,
`lib/project_info.dart`.

**Deliberately unchanged:** the Windows and macOS build identifiers (`mindpath_ai`
executable name). They are not submission platforms, and renaming a binary risks the
build for no visible gain. Also unchanged is `docs/viva/00-repo-map.md`, which is a
dated record of the repository before this change.

## Four things that look like mistakes but are not

**1. One feature flag still covers two modules.** `Features.historyAndChat` in
`lib/features.dart` now reads "History and the chatbot (Modules 11 and 12)". Under
Scheme A both were Module 11, so one flag made sense. Splitting the flag would have
been a code change inside a renumbering, so it was left as one. **It must be split
when Module 11 (History) ships before Module 12 (Chatbot)**; otherwise turning on
History would also show the unbuilt Chat screen.

**2. `ml/scripts/download_datasets.py:49` still says "Module 9". This is a
coincidence, not an oversight.** Under Scheme B, 9 meant the crisis class. In the
authoritative list, 9 is the Therapeutic Intervention and Safety Support System, and
crisis-language detection feeds that module's safety pathway. Both meanings fit, so
the number stayed and only the label was added: "Module 9 (Safety Support): crisis
class".

**3. BDD no longer appears in `PRODUCT.md`, but the decision is still recorded here.**
`PRODUCT.md:39` used to say "BDD is excluded and must not appear anywhere", a line
that broke its own rule. It now says "No other condition is in scope." For the
record:

- Body Dysmorphic Disorder (BDD) **was part of the approved Short Proposal**, as a
  third condition alongside OCD and Hoarding Disorder.
- It was **dropped from Long Proposal v3.0 onward**, which narrows the project to two
  conditions.
- **Reason: no public BDD dataset exists.** The project is built on publicly released
  datasets: HINDER for Hoarding Disorder, which carries expert Clutter Image Ratings,
  and a published Reddit corpus for OCD, whose labels come from distant supervision
  rather than clinical assessment. No open dataset of either kind could be found for
  Body Dysmorphic Disorder, so a BDD screening model could not have been trained or
  evaluated. Keeping BDD in scope would have meant promising a channel the project had
  no way to build, so the scope was narrowed to the two conditions the available data
  actually supports.
- This is a data-availability limit, not a clinical judgement about BDD.

**4. `docs/ARCHITECTURE.md` now has two rows numbered 7. That is correct.** The
FastAPI inference service is not a module of its own in the authoritative list. It is
infrastructure that **serves Modules 7 and 8**: it runs the screening models (7) and
produces their explanations for the report (8). The hoarding image model and the OCD
text model are both part of Module 7, Disorder-Specific AI Screening Models, so both
rows carry 7. Under Scheme A they were separate modules (5/7 and 6/8), which is why
the table used to show four different numbers.

## Alternatives considered

- **Keep the code's numbering and change the proposal.** Rejected: the Long Proposal
  is approved and is what the panel evaluates. The repository must follow it.
- **Leave old numbers in code comments and fix only the documents.** Rejected: code
  comments are what the team reads while building. Mixed numbering there is how the
  confusion started.
- **Map old to new by number with a fixed table.** Rejected: the schemes split the
  work differently, so the same old number can mean different things (old 9 covered
  explanations, the inference service and the report; old 11 covered three of today's
  modules). Each reference was mapped by its meaning, and the ambiguous ones were
  decided by the team, not guessed.

## Numbers a panel might ask for

| Figure | Value | Reproduce with |
|---|---|---|
| Outdated numbering schemes found | 2 (plus the authoritative one) | this note, table above |
| Module references renumbered | 27, in 11 files (29 changed lines: one line in `DATABASE-SCHEMA.md` became three) | `git show 803f918 -- lib docs ml` |
| References using an old number after the change | 0 | `grep -rniE "modules? [0-9]+" lib docs ml` and compare with the authoritative list |
| Places the exact title now appears | `README.md`, `pubspec.yaml`, web metadata, `CLAUDE.md`, About screen | `grep -rn "An Explainable AI System"` |
| Tests | 125 after renumbering, 127 after the About screen | `flutter test` |

## The hardest question, and the honest answer

**"Your P1 Mid demo and documents used different module numbers. Did the plan change
after approval?"**

No. The approved Long Proposal's twelve modules did not change. The team's own
working files had kept an earlier numbering, and that is what leaked into the code
and the documents. For example, the old working plan put the dataset work at Module 3
and the assessment engine at Module 4. In the approved plan they are Modules 4 and 5.
At the start of P1 Final, every reference was checked against the approved list and
corrected (commit `803f918`). The ambiguous ones were decided by the team, and the
record above lists each decision. The work done so far has not changed. Only its
labels have.
