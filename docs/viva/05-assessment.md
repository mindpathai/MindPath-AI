# Module 5 — Research-Based Assessment and Puzzle Engine

Entries are added after each step, newest last. Each follows the same headings, so it
can be defended out loud.

---

## Stage 1 of 4: the item banks (10 Dec 2026)

### What was built

The two validated questionnaires, the **OCI-R** (OCD) and the **SI-R** (Hoarding
Disorder), stored as data the scoring engine will read. No scoring, no adaptive
(IRT) engine and no screen were built in this stage.

| File | What it holds |
|---|---|
| `assets/instruments/oci_r.json`, `si_r.json` | **Structure**: number of items, subscales and which items belong to each, reverse-scored items, response range, cut-offs, citation, version. |
| `assets/instruments/oci_r.text.json`, `si_r.text.json` | **Wording**: respondent instructions, item text, response-point wording. **Every value is an empty placeholder today.** |
| `lib/scoring/instrument.dart` | One `Instrument` type for both questionnaires, and a strict reader that rejects a malformed or self-contradictory file. Pure Dart, no Flutter. |
| `test/instrument_bank_test.dart` | 25 tests: the real files load with the expected structure, and the reader rejects every kind of mistake it guards against. |

**No item text has been written, on purpose.** Every item's text is `null` and
marked `unverified`. The team will copy the wording from the two papers. Until every
item, the instructions and the response wording are present **and** marked as checked
against the paper, the instrument reports itself as incomplete (`isComplete` is false),
and the app must not show it to anyone.

Every fact in the files says where it came from:

| Status | Meaning |
|---|---|
| `paper` | Checked against the original paper |
| `secondary` | From another source, named in `source` (for example trial protocols) |
| `unverified` | Not yet checked against anything |

### What is verified and what is not (as of 10 Dec 2026)

| Fact | OCI-R | SI-R |
|---|---|---|
| Citation | Confirmed by the team, except the article title | Authors and year confirmed by the team. Journal 42(10), 1163–1182 as printed in another paper's reference list (Kellman-McFarlane et al., 2019). Not yet checked against the paper itself |
| Number of items | 18, confirmed | 23, from trial protocols |
| Response range | 0–4 distress, five points, confirmed | 0–4, total 0–92, from trial protocols |
| Time frame | Past month, confirmed | **Unknown** |
| Subscale membership | **Unverified**: six subscales of three is confirmed, but which items go where was proposed from memory | From trial protocols: Clutter 9 items, Difficulty Discarding/Saving 7, Acquisition 7 |
| Reverse-scored items | **Unverified**: believed to be none | From trial protocols: items 2 and 4 |
| Cut-offs | **Not entered.** Not yet taken from the paper | Total 41, Clutter > 15, Difficulty Discarding > 13, Acquisition > 13, all from secondary sources (see below). Recorded, but **none is usable yet** |
| Instructions, item text, response wording | **Placeholder** | **Placeholder** |

### Open issues recorded here so they are not lost

**1. The SI-R total cut-off: 41, by team decision, with an open question.**

**The decision (10 Dec 2026):** use **41**, the value in widest use. 40 and 42 also
circulate.

**Where 41 comes from.** This was read directly from the open-access paper, not
recalled:

- *Kellman-McFarlane et al. (2019), "Saving Inventory – Revised: Psychometric
  performance across the lifespan", Journal of Affective Disorders 252, 358–364,
  doi:10.1016/j.jad.2019.04.007, PMC7294600.* It calls 41 the cut-off that "has
  customarily been used". It does not derive 41 itself.
- It traces 41 to a brief mention in *Tolin, Meunier, Frost & Steketee (2011), Journal
  of Anxiety Disorders 25, 43–48, doi:10.1016/j.janxdis.2010.08.001*. That paper refers
  to an **unpublished** ROC analysis of 74 people who hoard and 58 community controls.
- **Kellman-McFarlane et al.'s own recommendation is lower:** "SI-R ≥ 39" for the full
  sample, from their own ROC analysis. They also report that the best cut-off changes
  with age: 43 for people under 40, 33 for people over 60.
- In their table, 40, 41 and 42 have nearly the same accuracy, as Youden's J:
  - 40: J 0.74, sensitivity 92.2%, specificity 81.9%;
  - 41: J 0.74, sensitivity 91.3%, specificity 82.8%;
  - 42: J 0.73, sensitivity 89.5%, specificity 83.3%.

  That is probably why all three circulate.

**Still open: does 41 mean "above 41" or "41 or above"?** Neither source says. Kellman-
McFarlane et al. write their own cut-offs as "≥", but give 41 as a bare number. This
decides the result for anyone scoring exactly 41. So the file stores 41 with
`comparison` empty, and the code treats the cut-off as unresolved until that is
settled. **Questions for the team and supervisor:**

- should the app follow the conventional 41, or the more recent evidence for 39?
- should the cut-off depend on age, given that our users are adults of all ages?

**2. The SI-R subscale cut-offs: three sources, three sets of values.**

The uniform "above 13" was dropped. The file now follows the **IOCDF scoring sheet**, as
the team decided, marked `secondary`. Two published sources give different values:

| Subscale (maximum) | IOCDF sheet (encoded) | Tolin et al. (2011) | Kellman-McFarlane et al. (2019) |
|---|---|---|---|
| Clutter (0–36) | > 15 | 17 | 17 |
| Difficulty Discarding (0–28) | > 13 | 14 | 13 |
| Acquisition (0–28) | > 13 | 9 | 11 |

The published values are given as bare numbers, so "above" vs "at or above" is unknown
for them too. **Acquisition** is where the sources disagree most: "above 13" on the
IOCDF sheet against 9 or 11 in the papers. Someone with an Acquisition score of 12
would screen positive by the papers and negative by the sheet. This needs settling
before any subscale cut-off is used. Kellman-McFarlane et al. also report subscale
cut-offs that vary with age.

**3. Which SI-R version we encode.** An "SI-R (Modified Format)" is also in wide use. We
encode the **original SI-R item numbering from Frost, Steketee & Grisham (2004)**. Item
numbers matter: the subscale key and the reverse-scored items 2 and 4 are only correct
for the numbering they were written against. The key came from trial protocols, so the
team must confirm that those protocols used the 2004 numbering and not the Modified
Format.

**4. Licence for the item wording.** It is not yet known whether the OCI-R and SI-R
wording may be reproduced in an app and in a public GitHub repository. The question
has gone to the supervisor. That is why the wording lives in separate `*.text.json`
files: they can be git-ignored and the structure files, the build and all tests still
work. This was tested by removing both files and running the tests (25 of 25 passed).
`pubspec.yaml` lists the folder rather than each file, so a missing text file does not
break the build either.

**5. DECISION NEEDED: the OCI-R's hoarding items overlap with the SI-R.**

*Not decided. The team will decide with the supervisor. This section only sets out the
options.*

**The problem.** The OCI-R has a three-item Hoarding subscale. Hoarding Disorder has
been a separate diagnosis from OCD since DSM-5 (2013), and the app screens for it
separately with the SI-R. Wootton et al. (2015) support scoring the OCI-R as a
**15-item OCD measure**, with the hoarding items handled separately (full reference to
be added). That leaves two questions:

- (a) does the OCD severity score use all **18** items or **15**?
- (b) does hoarding evidence come from the **SI-R alone**, or from the SI-R **and** the
  OCI-R hoarding items?

| Option | OCD score | Hoarding evidence | For | Against |
|---|---|---|---|---|
| **A** | OCI-R, 18 items | SI-R only | The instrument exactly as published and validated. The OCI-R total cut-off was set on the 18-item total. | Hoarding symptoms raise the OCD score. Someone who hoards but has no OCD could cross the OCD cut-off, so the two screens are not cleanly separated. |
| **B** | OCI-R, 15 items | SI-R only | Matches DSM-5's separation and Wootton et al. (2015). Each condition gets its own measure, which helps the report explain the result. | The published 18-item cut-off no longer applies; a 15-item cut-off must come from the literature (whether Wootton et al. give one is not yet checked). The three hoarding items would be asked and then ignored, or dropped, which changes the instrument as administered. |
| **C** | OCI-R, 15 items | SI-R **plus** the three OCI-R hoarding items | Uses every answer the person gives. | Two questionnaires measuring the same thing are **not independent evidence**. The fusion and abstention design treats channels as independent, so agreement between them would look stronger than it is, and the three items would count twice. |
| **D** | Both 18 and 15 reported | SI-R only | Comparable with studies that use either version. | Two OCD numbers on one report is the kind of unclarity the panel marked down. |

**What the choice affects:**

- the scoring engine (Stage 2);
- which items the adaptive engine may choose from (Stage 3);
- the Module 6 feature map, which lists which score feeds which model;
- the report.

**It does not affect the data files.** The hoarding items are already their own
subscale, so a 15-item score is simply the total minus that subscale, and any option
can be built without changing them.

**Before deciding, check:**

- does Wootton et al. (2015) give a validated 15-item cut-off?
- does the OCI-R paper's cut-off rely on the hoarding items?

**6. A known limitation of the SI-R itself.** A 2023 congeneric study confirmed the
SI-R's three-factor structure (Clutter, Difficulty Discarding, Acquisition) as valid and
well-fitting, but suggested the wording of some items could be improved (full reference
to be added). We record this as a limitation of the instrument, and **we do not change
any wording ourselves**. A reworded item would no longer be the validated SI-R, and any
improvement has to come from the instrument's authors and be re-validated.

### What the team must supply from the papers

**OCI-R:** Foa et al. (2002), Psychological Assessment, 14(4), 485–496.

- the exact text of items 1–18;
- the respondent instructions;
- the wording of points 0–4;
- the subscale membership;
- whether any item is reverse-scored;
- the cut-off(s);
- the article title.

**SI-R:** Frost, Steketee & Grisham (2004), Behaviour Research and Therapy.

- a check of the citation against the paper itself (journal and pages are currently from another paper's reference list);
- the exact text of items 1–23;
- the instructions;
- the time frame;
- the response wording for each item;
- confirmation of the subscale key, the reverse items and the cut-offs against the
  paper.

For every value: paste it exactly, set its status to `paper`, and put the page number
in `source`.

### Why it was built this way

- **The main risk is wrong words, not wrong code.** A validated instrument with one
  item reworded is no longer the validated instrument, and results from it cannot
  claim the paper's validity. So the wording is kept as plain data that someone can
  check against the paper line by line without reading Dart, and nothing was written
  from memory.
- **The structure is stored the way the papers print it.** Papers give a scoring key
  ("Clutter: 1, 3, 5, …") and a list of reverse-scored items. The files mirror that
  layout, which makes the comparison direct. The code then gives each item its own
  subscale, reverse flag and response scale.
- **One type holds both instruments.** Both are numbered items on a 0–4 scale grouped
  into subscales. The one real difference is that the SI-R words its response points
  differently for different blocks of items, while the OCI-R uses one shared wording.
  So response wording can be set per item, and falls back to the instrument's shared
  wording when it isn't.
- **The reader is strict.** It refuses a file if:
  - an item is in two subscales or in none;
  - a subscale names an item that doesn't exist;
  - a reverse-scored item doesn't exist;
  - a cut-off is above the highest possible score;
  - a status is not one of the three allowed values;
  - the text file is for another instrument or has the wrong number of items.

  A data mistake should stop the app at load time, not silently change someone's
  score.
- **Provenance is part of the data.** Every fact carries how far it has been checked.
  Before a panel, the files themselves answer "how do you know item 4 is
  reverse-scored?".

### Alternatives considered and why they were rejected

| Alternative | Why not |
|---|---|
| Dart constants in code | Simpler to load and typed, but the wording would be buried in source code. Checking against the paper would need a programmer, and Python could not read it if Module 6 or 7 needs the item structure. |
| Wording and structure in one file | The wording could not then be withheld for licence reasons without also removing the structure the engine and tests need. |
| Writing item text from memory and flagging it "to check" | Rejected outright. A plausible but slightly wrong item is harder to catch than an empty one, and would quietly invalidate every score built on it. |
| Keeping the SI-R total cut-off as a range (40–42) | That was Stage 1's first version. The team then chose 41 as the value in widest use. The disagreement is not hidden: the other values, the source of 41 and the newer evidence for 39 are recorded next to it in `si_r.json` and in issue 1. |
| Items listing their own subscale (instead of subscales listing items) | Harder to compare against a published scoring key, which lists items per subscale. |

### Any model, algorithm or library used, and why

None beyond the Dart standard library. The JSON is read with `dart:convert`, and the
reader is hand-written so every error names the exact field that is wrong. No
psychometric algorithm runs in this stage. Scoring (sums, reverse scoring, subscale
totals) is Stage 2, and the adaptive IRT engine is Stage 3.

### Numbers a panel might ask for

| Figure | Value | Where it comes from |
|---|---|---|
| OCI-R items, subscales | 18 items, 6 subscales × 3 | Team-confirmed; `oci_r.json` |
| OCI-R score range | 0–72 total, 0–12 per subscale | 18 × 4; `Instrument.maxTotal` |
| SI-R items | 23: Clutter 9, Difficulty Discarding 7, Acquisition 7 | Trial protocols; `si_r.json` |
| SI-R score range | 0–92 total; Clutter 0–36, others 0–28 | 23 × 4; tested |
| SI-R reverse-scored items | 2 (Acquisition), 4 (Difficulty Discarding) | Trial protocols; tested |
| SI-R total cut-off | **41** (team decision). "Above" vs "at or above" still unresolved | Tolin et al. (2011), via Kellman-McFarlane et al. (2019) |
| Accuracy at 41 in that study's sample | Sensitivity 91.3%, specificity 82.8% | Kellman-McFarlane et al. (2019), Table 2 |
| Same study's own recommended cut-off | ≥ 39 overall; 43 under age 40, 33 over age 60 | Kellman-McFarlane et al. (2019) |
| SI-R subscale cut-offs encoded | Clutter > 15, Difficulty Discarding > 13, Acquisition > 13 | IOCDF scoring sheet; papers differ (see issue 2) |
| Item texts written so far | 0 of 41 | `*.text.json` |
| Tests | 25 new; 152 in total, all passing | `flutter test` |

### The hardest question a panel could ask, and the honest answer

**"How do you know the questions in your app are the real OCI-R and SI-R, word for
word?"**

At this stage there are no questions in the app at all, and that is deliberate. The
wording has not been entered yet. When it is, each item will be copied from the
original paper, marked as checked, and given the page number it came from. The app
refuses to show an instrument until every item has that mark.

The limit, stated plainly: the mark is set by a person. Nothing in the code stops
someone editing an item's wording and leaving the mark in place. The safeguard today
is review. The wording files are small, and any change to them appears in the commit
history line by line. If that is not enough, a later step could store a fingerprint
of each checked item's text so an edit clears the mark automatically. That is not
built.

A likely follow-up is **"And what is your SI-R cut-off, and where does it come from?"**
The honest answer: 41, the value in widest use. It traces back to an unpublished
analysis mentioned in Tolin et al. (2011), and Kellman-McFarlane et al. (2019) describe
it as the customary value. Their own data suggest 39 and show that the best value
changes with age. We know this and have recorded it. We have not yet settled whether a
score of exactly 41 counts as positive, so the app does not use the cut-off until that
is decided.
