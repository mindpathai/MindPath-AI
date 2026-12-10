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
| `assets/instruments/oci_r.json`, `si_r.json` | **Structure**: number of items, subscales and which items belong to each, reverse-scored items, response range, cut-off bands with the sources behind them, references, citation, version. |
| `assets/instruments/oci_r.text.json`, `si_r.text.json` | **Wording**: respondent instructions, item text, response-point wording. **Every value is an empty placeholder today.** |
| `lib/scoring/instrument.dart` | One `Instrument` type for both questionnaires, and a strict reader that rejects a malformed or self-contradictory file. Pure Dart, no Flutter. |
| `test/instrument_bank_test.dart` | 30 tests: the real files load with the expected structure and bands, and the reader rejects every kind of mistake it guards against. |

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
| Cut-offs | **Bands** for the 15-item OCI-OCD (12) and the 3-item OCI-HD (6), from Wootton et al. (2015); none for the 18-item total, on purpose (issue 5). Unverified | **Bands** with an inconclusive zone, derived from every source's cut-off (issue 1). Every source value is unverified, so **none is usable yet** |
| Instructions, item text, response wording | **Placeholder** | **Placeholder** |

### Open issues recorded here so they are not lost

**1. SI-R cut-offs are bands, not single thresholds.**

**Why.** The instrument's own literature does not agree on a threshold. Read directly
from the papers, the total cut-off is given as 39, 41 and others, and every subscale
has two or three different values. A screening tool that hides that disagreement
behind one number is overclaiming: it would tell someone scoring 40 that they screen
positive or negative when the published evidence cannot say which. This is the
abstention principle in `CLAUDE.md` applied to scoring. Where the evidence does not
support a confident answer, the app gives none and says why.

**How.** Each scale has three zones:

- **negative**: every source calls this score negative;
- **positive**: every source calls this score positive;
- **inconclusive**: in between. The app will say that published sources disagree in
  this range, so it will not call it.

The zones are **derived** from the sources, not typed in by hand. Each source keeps
its own value and its own **rule**, exactly as it words it:

- "≥ 39": 39 itself is positive;
- "> 13": 13 itself is negative;
- a bare number ("a cut-off of 41"): the source does not say, so the band allows
  both readings.

The last score every source calls negative is the **negative boundary**. The first
score every source calls positive, however it is read, is the **positive boundary**.
The file states both boundaries so a reader can see them, and the reader rejects the
file if they do not follow from the sources. Every boundary can be traced to the
source that set it.

This also settles the "above 41 or 41 and above" question. 41 now falls inside the
total's inconclusive zone whichever way it is read, so no single integer flips a
result.

**The bands as encoded (10 Dec 2026).** Every source value is `unverified` until
checked against its paper. These are the current values, not final ones.

| Scale (range) | Sources: value and rule | Negative | Inconclusive | Positive |
|---|---|---|---|---|
| Total (0–92) | Kellman-McFarlane 2019: 39, "≥" · Tolin 2011: 41, bare | ≤ 38 | 39–41 | ≥ 42 |
| Clutter (0–36) | Tolin 2011: 17, bare · Kellman-McFarlane 2019: 17, bare · *(IOCDF sheet: 15, ">", excluded)* | ≤ 16 | 17 | ≥ 18 |
| Difficulty Discarding (0–28) | Tolin 2011: 14, bare · Kellman-McFarlane 2019: 13, bare · *(IOCDF sheet: 13, ">", excluded)* | ≤ 12 | 13–14 | ≥ 15 |
| Acquisition (0–28) | Tolin 2011: 9, bare · Kellman-McFarlane 2019: 11, bare · *(IOCDF sheet: 13, ">", excluded)* | ≤ 8 | 9–11 | ≥ 12 |

**How this differs from the team's first sketch, and why.** The team's rule was "at or
below the lowest published cut-off is negative, at or above the highest is positive".
Applied to bare numbers, that rule contradicted two sources on their own terms:

| Scale | First sketch | Encoded | Why |
|---|---|---|---|
| Total | ≤ 39 / 40–41 / ≥ 42 | ≤ 38 / 39–41 / ≥ 42 | Kellman-McFarlane write "SI-R ≥ 39", so 39 is positive by that source. A bare 41 may mean "above 41". |
| Clutter | ≤ 15 / 16 / ≥ 17 | ≤ 16 / 17 / ≥ 18 | A bare 17 may mean "above 17". The IOCDF sheet's 15 is no longer used. |
| Difficulty Discarding | not given | ≤ 12 / 13–14 / ≥ 15 | Bare 13 and 14, read both ways. |
| Acquisition | ≤ 9 / 10–12 / ≥ 13 | ≤ 8 / 9–11 / ≥ 12 | A bare 9 may mean "9 or above"; a bare 11 may mean "above 11". The IOCDF sheet's 13 is no longer used. |

**Which source set each boundary.**

| Scale | Negative boundary, set by | Positive boundary, set by |
|---|---|---|
| Total | ≤ 38: Kellman-McFarlane 2019, "SI-R ≥ 39" makes 39 positive | ≥ 42: Tolin 2011, a bare 41 may mean "above 41" |
| Clutter | ≤ 16: Tolin 2011 and Kellman-McFarlane 2019, a bare 17 may mean "17 or above" | ≥ 18: Tolin 2011 and Kellman-McFarlane 2019, a bare 17 may mean "above 17" |
| Difficulty Discarding | ≤ 12: Kellman-McFarlane 2019, a bare 13 may mean "13 or above" | ≥ 15: Tolin 2011, a bare 14 may mean "above 14" |
| Acquisition | ≤ 8: Tolin 2011, a bare 9 may mean "9 or above" | ≥ 12: Kellman-McFarlane 2019, a bare 11 may mean "above 11" |

**DECIDED (team, 10 Dec 2026): bare numbers are read both ways.** Reading them as "at
or above" would narrow each band by about a point. That would make the result look more
decisive than the evidence is, which is the overclaiming this design avoids. The
cautious reading stays.

**DECIDED (team, 10 Dec 2026): a cut-off value with no identifiable source is not
used.** A number nobody can trace should not shape a clinical band. 40 and 42 had no
source proposing them: the team had seen them circulating, and in Kellman-McFarlane et
al. they appear only as candidate rows in a table. Both were dropped, and the total band
was recomputed from what remains. It is now ≤ 38 / 39–41 / ≥ 42, down from
≤ 38 / 39–42 / ≥ 43.

**DECIDED (team, 10 Dec 2026): the IOCDF sheet is excluded, by the same rule.** The only
copy found was a handout reproduced on a slide-sharing site, not a primary source, and
a clinical threshold should not rest on that. Its values stay in `si_r.json`, marked
`excluded` with the reason, but they shape no band. The bands above are papers-only.

**Reinstating it.** If the team finds the sheet on iocdf.org itself, with a document
title and date, delete the `excluded` field from its three entries. The bands would
then go back to:

- Clutter: ≤ 15 / 16–17 / ≥ 18
- Difficulty Discarding: unchanged
- Acquisition: ≤ 8 / 9–13 / ≥ 14

**Where the total values come from.** This was read directly from the open-access
paper, not recalled:

- *Kellman-McFarlane et al. (2019), Journal of Affective Disorders 252, 358–364,
  doi:10.1016/j.jad.2019.04.007, PMC7294600.* It describes 41 as the cut-off that "has
  customarily been used", and recommends "SI-R ≥ 39" from its own ROC analysis.
- It traces 41 to a brief mention in *Tolin, Meunier, Frost & Steketee (2011), Journal
  of Anxiety Disorders 25, 43–48, doi:10.1016/j.janxdis.2010.08.001*. That paper refers
  to an **unpublished** ROC analysis of 74 people who hoard and 58 community controls.
  The Tolin subscale values (14, 17, 9) are as quoted by Kellman-McFarlane et al.
- **40 and 42 were dropped** (decision above). Neither has a source that proposes it.
- In that Table 2, 40, 41 and 42 have nearly the same accuracy (Youden's J):
  - 40: J 0.74, sensitivity 92.2%, specificity 81.9%;
  - 41: J 0.74, sensitivity 91.3%, specificity 82.8%;
  - 42: J 0.73, sensitivity 89.5%, specificity 83.3%.

  This is why one exact threshold cannot be defended.
- The IOCDF scoring sheet was excluded: no primary source (see above).

**2. Known limitation: the best cut-off changes with age.** Kellman-McFarlane et al.
(2019, Table 3) found the optimal cut-offs differ by age group:

| Age group | Total | Clutter | Difficulty Discarding | Acquisition |
|---|---|---|---|---|
| Up to 40 | 43 | 17 | 15 | 11 |
| 40–60 | 39 | 15 | 13 | 8 |
| Over 60 | 33 | 16 | 12 | 9 |

The paper writes the age bands inconsistently ("<40" in one place, "≤40" in
another). MindPath AI is for adults aged 18 and over and **does not collect age**, so
it uses one band for all adults, built from the full-sample values. **That is an
approximation.** It is probably too lenient for older adults and too strict for younger
ones. Adjusting by age is **out of scope** and is not built.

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
work. This was tested by removing both files and running the instrument tests (30 of 30 passed, re-run on 10 Dec 2026 after the band change).
`pubspec.yaml` lists the folder rather than each file, so a missing text file does not
break the build either.

**5. DECIDED (team, 10 Dec 2026): OCD is screened on the 15-item OCI-OCD; hoarding on
the SI-R, with the OCI-HD as a cross-check.**

**The decision.**

- **OCD score:** the 15-item **OCI-OCD**, cut-off 12 (Wootton et al., 2015). Read both
  ways, that gives the band **≤ 11 / 12 / ≥ 13**.
- **Hoarding score:** the **SI-R** total, the richer instrument for hoarding.
- **Cross-check:** the 3-item **OCI-HD**, cut-off 6, band **≤ 5 / 6 / ≥ 7**. It is a
  cross-check only, never the hoarding score.
- The 18-item OCI-R total is still calculated, but it has **no band**, on purpose.

**Why.** A person with hoarding disorder and no OCD scores on the three hoarding items.
With the 18-item total they would read as mildly OCD-positive when they are not. The
app screens the two conditions separately, so using the total would build that
misclassification into the product. DSM-5 separated hoarding from OCD, and Wootton et
al. (2015) validated scoring the OCI-R as OCI-OCD plus OCI-HD.

**The cross-check feeds abstention.** If the OCI-HD and the SI-R **clearly disagree**
(one in its positive zone, the other in its negative zone), hoarding is reported as
**inconclusive**, rather than taking the SI-R alone. This is the channel-disagreement
rule in `CLAUDE.md`, applied to two instruments. In every other case the SI-R result
stands:

- they agree;
- either one is inconclusive;
- the person did not take the OCI-R.

**The options that were weighed** are kept below as the record.

**The problem.** The OCI-R has a three-item Hoarding subscale. Hoarding Disorder has
been a separate diagnosis from OCD since DSM-5 (2013), and the app screens for it
separately with the SI-R.

**What Wootton et al. (2015) say.** This was read directly from the open-access
manuscript:

- *Wootton, B. M., Diefenbach, G. J., Bragdon, L. B., Steketee, G., Frost, R. O., &
  Tolin, D. F. (2015). A contemporary psychometric evaluation of the Obsessive
  Compulsive Inventory – Revised (OCI-R). Psychological Assessment, 27(3), 874–882.
  doi:10.1037/pas0000075. PMC4530108.*
- **The split.** They divide the OCI-R into:
  - **OCI-OCD**: the 15 items outside the hoarding subscale, covering five
    dimensions, scored 0–60;
  - **OCI-HD**: the three hoarding items, scored 0–12.

  They give **no item numbers**, so this paper cannot be used to check our OCI-R
  subscale key.
- **Their cut-offs.**
  - **OCI-OCD: 12.** Sensitivity .82, specificity .83, positive predictive power .61,
    AUC .91.
  - **OCI-HD: 6.** Sensitivity .92, specificity .93, AUC .97.

  Both are bare numbers, so "≥" or ">" is not stated. They derived no cut-off for the
  18-item total.
- **The original 18-item cut-off.** They quote Foa et al. (2002) as recommending **21**
  to distinguish OCD from people without anxiety disorders. Other authors recommend
  anywhere from 14 to 36 for various populations.

That leaves two questions:

- (a) does the OCD severity score use all **18** items or **15**?
- (b) does hoarding evidence come from the **SI-R alone**, or from the SI-R **and** the
  OCI-R hoarding items?

| Option | OCD score | Hoarding evidence | For | Against |
|---|---|---|---|---|
| **A** | OCI-R, 18 items | SI-R only | The instrument exactly as published and validated. The OCI-R total cut-off was set on the 18-item total. | Hoarding symptoms raise the OCD score. Someone who hoards but has no OCD could cross the OCD cut-off, so the two screens are not cleanly separated. |
| **B** | OCI-R, 15 items | SI-R only | Matches DSM-5's separation and Wootton et al. (2015). Each condition gets its own measure, which helps the report explain the result. | The 18-item cut-off (21) no longer applies. The 15-item cut-off (12) comes from one study, so under the band rule it would leave its own value inconclusive (≤ 11 / 12 / ≥ 13). The three hoarding items would be asked and then ignored, or dropped, which changes the instrument as administered. |
| **C** | OCI-R, 15 items | SI-R **plus** the three OCI-R hoarding items | Uses every answer the person gives. Wootton et al. found the three items separate hoarding well on their own (OCI-HD, AUC .97). | Two questionnaires measuring the same thing are **not independent evidence**. The fusion and abstention design treats channels as independent, so agreement between them would look stronger than it is, and the three items would count twice. |
| **D** | Both 18 and 15 reported | SI-R only | Comparable with studies that use either version. | Two OCD numbers on one report is the kind of unclarity the panel marked down. |

**What the choice affects:**

- the scoring engine (Stage 2);
- which items the adaptive engine may choose from (Stage 3);
- the Module 6 feature map, which lists which score feeds which model;
- the report.

**It does not affect the data files.** The hoarding items are already their own
subscale, so a 15-item score is simply the total minus that subscale, and any option
can be built without changing them.

**Chosen:** Option B for the OCD score. The OCI-HD is used only to trigger abstention,
not counted as hoarding evidence, which avoids Option C's double counting.

**Still to check:**

- whether any later study confirms 12 for the OCI-OCD, since one study is a thin basis
  for a cut-off;
- the OCI-OCD and OCI-HD are built from our OCI-R subscale key, which is unverified.
  If the key is wrong, they are wrong.

**6. A known limitation of the SI-R itself.** *Wilson, L. A., Scarfo, J., Suleyman, E.,
Rehm, I. C., & Baldwin, P. A. (2023). A latent factor approach to the Saving Inventory –
Revised: Congeneric evaluation of construct and content validity. Journal of Affective
Disorders, 323, 689–697. doi:10.1016/j.jad.2022.12.013. PMID 36526114.* (Journal,
volume, pages and DOI taken from the NCBI PubMed record, not from memory.)

The abstract says:

- the three-factor structure "was confirmed as a valid, reliable and good fitting
  model", though the Difficulty Discarding and Clutter subscales "were required to
  covary";
- "revision of item wording may improve content validity".

It also names its own limitations: the data were collected during the 2020 COVID-19
pandemic, and participants' diagnoses were not verified.

We record the wording point as a limitation of the instrument, and **we do not change
any wording ourselves**. A reworded item would no longer be the validated SI-R, and any
improvement has to come from the instrument's authors and be re-validated.

### What the team must supply from the papers

**OCI-R:** Foa et al. (2002), Psychological Assessment, 14(4), 485–496.

- the exact text of items 1–18;
- the respondent instructions;
- the wording of points 0–4;
- the subscale membership;
- whether any item is reverse-scored;
- the cut-off(s), once the 18- vs 15-item decision is made;
- a check of the citation against the paper itself (the title now matches the reference list of Wootton et al., 2015).

**SI-R:** Frost, Steketee & Grisham (2004), Behaviour Research and Therapy.

- a check of the citation against the paper itself (journal and pages are currently from another paper's reference list);
- the exact text of items 1–23;
- the instructions;
- the time frame;
- the response wording for each item;
- confirmation of the subscale key and the reverse items against the paper;
- for every cut-off source: its value and its exact wording ("≥", ">" or a bare number), checked against that source;
- only if the team wants it reinstated: the IOCDF scoring sheet on iocdf.org, with its title and date.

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
  - a cut-off band's boundaries do not follow from its sources, or go above the highest possible score;
  - a cut-off source cites a reference that is not listed;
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
| The 18-item OCI-R total as the OCD score | Rejected (issue 5): the three hoarding items would make someone with hoarding disorder and no OCD read as mildly OCD-positive. |
| Adding the OCI-HD to the SI-R as hoarding evidence | Rejected (issue 5): two measures of the same thing are not independent, so it would count the hoarding items twice. The OCI-HD can only trigger abstention. |
| Reading bare cut-offs as "at or above" | Rejected (issue 1): narrows the bands by about a point and makes results look more decisive than the evidence is. |
| One cut-off per scale (for example SI-R total 41) | It hides real disagreement between sources, and needs an "above or at or above" ruling that no source gives. A score of exactly 41 would flip between positive and negative on that ruling alone. Replaced by bands. |
| Band boundaries typed in by hand from the lowest and highest bare values | That was the first sketch. Two of its boundaries contradicted the sources they came from (39 under "≥ 39", 13 under "> 13"). Deriving the boundaries from each source's own wording makes that impossible, and the reader enforces it. |
| Age-specific cut-offs | The app does not collect age, and adding age adjustment is out of scope. Recorded as a limitation (issue 2). |
| Items listing their own subscale (instead of subscales listing items) | Harder to compare against a published scoring key, which lists items per subscale. |

### Any model, algorithm or library used, and why

None beyond the Dart standard library. The JSON is read with `dart:convert`, and the
reader is hand-written so every error names the exact field that is wrong.

The one rule in this stage is the **band derivation** (issue 1). For each source, take
the lowest score it might call positive and the lowest score it certainly calls
positive. The negative boundary is just below the smallest of the first; the positive
boundary is the largest of the second. It is a direct reading of the sources, not a
statistical method. Scoring (sums, reverse scoring, subscale totals, placing a score
in a zone) is Stage 2, and the adaptive IRT engine is Stage 3.

### Numbers a panel might ask for

| Figure | Value | Where it comes from |
|---|---|---|
| OCI-R items, subscales | 18 items, 6 subscales × 3 | Team-confirmed; `oci_r.json` |
| OCI-R score range | 0–72 total, 0–60 OCI-OCD, 0–12 OCI-HD and per subscale | `Instrument.maxScore`; tested |
| SI-R items | 23: Clutter 9, Difficulty Discarding 7, Acquisition 7 | Trial protocols; `si_r.json` |
| SI-R score range | 0–92 total; Clutter 0–36, others 0–28 | 23 × 4; tested |
| SI-R reverse-scored items | 2 (Acquisition), 4 (Difficulty Discarding) | Trial protocols; tested |
| SI-R total band | Negative ≤ 38, inconclusive 39–41, positive ≥ 42 | Derived from 2 sources; `si_r.json` |
| OCI-OCD band (OCD score) | Negative ≤ 11, inconclusive 12, positive ≥ 13 | Wootton et al. (2015); `oci_r.json` |
| OCI-HD band (cross-check) | Negative ≤ 5, inconclusive 6, positive ≥ 7 | Wootton et al. (2015); `oci_r.json` |
| Cut-off values dropped for having no source | 40 and 42 (SI-R total) | Team decision, 10 Dec 2026 |
| SI-R subscale bands (papers only) | Clutter ≤ 16 / 17 / ≥ 18; Difficulty Discarding ≤ 12 / 13–14 / ≥ 15; Acquisition ≤ 8 / 9–11 / ≥ 12 | Derived from 2 sources each (Tolin 2011, Kellman-McFarlane 2019); tested |
| Cut-off in widest use | 41, traced to an unpublished analysis in Tolin et al. (2011) | Kellman-McFarlane et al. (2019) |
| Accuracy at 41 in that study's sample | Sensitivity 91.3%, specificity 82.8% | Kellman-McFarlane et al. (2019), Table 2 |
| Same study's own recommended cut-off | ≥ 39 overall; 43 under age 40, 33 over age 60 | Kellman-McFarlane et al. (2019) |
| OCI-OCD (15 items) and OCI-HD (3 items) cut-offs | 12 and 6 | Wootton et al. (2015) |
| Original OCI-R (18 items) cut-off | 21 | Foa et al. (2002), as quoted by Wootton et al. (2015) |
| Item texts written so far | 0 of 41 | `*.text.json` |
| Tests | 38 for the item banks; 183 in total, all passing | `flutter test` |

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

A likely follow-up is **"And what is your SI-R cut-off?"**

We deliberately do not have one, because the literature does not agree on one:

- the value in widest use, 41, traces back to an unpublished analysis mentioned in
  Tolin et al. (2011);
- the most recent paper we read recommends 39;
- cut-offs of 40 to 42 perform almost identically in that paper's data, and we do
  not use 40 or 42 at all, because no source proposes them.

So the app uses a band for the SI-R total:

| Total score | What the app says |
|---|---|
| 38 or below | Negative |
| 42 or above | Positive |
| 39 to 41 | Inconclusive, because published sources disagree in this range |

Each boundary names the source that set it. The subscales work the same way.

What we have not done yet:

- checked any of these values against the original papers;
- adjusted for age. The best cut-off changes with age, and the app does not collect
  age, so one adult band is an approximation.

Until the values are checked, the app does not use the bands.

---

## Stage 2 of 4: the deterministic scoring engine (10 Dec 2026)

### What was built

`lib/scoring/scoring.dart` turns a person's answers into scores and places each score
in its band. It is pure Dart with no Flutter, the same answers always give the same
result, and it runs on the phone without a network. No screen and no adaptive (IRT)
engine were built.

| Part | What it does |
|---|---|
| `ScoreSheet.score` | Takes the answers (item id → chosen point) and returns every score: the total, each subscale and each composite (OCI-OCD, OCI-HD). Reverse-scored items count `min + max − answer`, so on 0–4 an answer of 0 counts 4. |
| `zoneOf` | Places a score in its band: **negative** at or below the lower boundary, **positive** at or above the upper one, **inconclusive** in between. |
| `Screen` | One score in its band, with `evidenceChecked`: true only when the item wording, the structure behind the score and every source behind the band have been checked against the papers. **The app must not present a result where it is false.** Today it is false for every real result. |
| `CrossCheckedScreen` | The hoarding rule from issue 5. The SI-R total decides. The OCI-HD can only make the result inconclusive, when the two are in opposite clear zones. If the person did not take the OCI-R, the SI-R stands alone. |

**What it refuses to do:**

- **score an incomplete questionnaire**: any unanswered item stops it, and the error
  names the item. Nothing is filled in or prorated.
- **accept an answer off the scale**, or for an item the instrument does not have;
- **screen a score that has no band.** For example, the 18-item OCI-R total is
  calculated but has no band, so it cannot be screened.

**Tests:** 18 in `test/scoring_test.dart`.

- Most run on a made-up four-item instrument whose every score can be worked out by
  hand: answers 1, 1, 2, 4 with item 2 reversed give 1 + 3 + 2 + 4 = 10.
- The rest run on the real files:
  - all-zero SI-R answers give 8, because items 2 and 4 are reversed;
  - a person who answers only the three hoarding items of the OCI-R screens
    **negative** on the OCI-OCD and **positive** on the OCI-HD, which is decision 1
    working as intended;
  - an SI-R-positive, OCI-HD-negative pair comes out **inconclusive**.

**Checking the tests themselves.** The engine was broken on purpose twice, and the
tests caught both:

- removing reverse scoring failed 2 tests;
- moving the negative boundary by one failed 2 others.

### Why it was built this way

- **Scoring is arithmetic, so it runs on the phone.** `CLAUDE.md` makes the rule-based
  score the offline fallback, and adding up 15 or 23 numbers needs no server.
- **The result carries its own evidence flag.** A score from an unverified subscale key
  or an unchecked band looks exactly like a real one. So every `Screen` says whether
  everything behind it has been checked, and presenting it can be blocked on that one
  flag.
- **Abstention is part of the result, not an afterthought.** "Inconclusive" is one of
  the three zones the engine returns. It is not an error or a missing value, so the
  report has to handle it.
- **The cross-check is one-sided on purpose.** The SI-R is the richer hoarding
  instrument (team decision). The OCI-HD may stop a confident answer but may not
  create one.

### Alternatives considered and why they were rejected

| Alternative | Why not |
|---|---|
| Prorating missing answers (for example, averaging the answered items) | Published prorating rules for these instruments have not been checked. Inventing one would make the score a different instrument. Refused until the team finds the rule in the papers. |
| Scoring on the server | Fails the offline requirement, and adds a network round trip to plain addition. |
| Returning a number only, and letting the screen decide what it means | The meaning (negative, inconclusive, positive) comes from the bands. Splitting it across two places is how a screen could quietly drop "inconclusive". |
| A symmetric cross-check, where the OCI-HD could also make a negative SI-R positive | Three items would then be able to overrule a 23-item instrument. |

### Any model, algorithm or library used, and why

No model and no library beyond the Dart standard library. The rules are:

- **sum** the item scores;
- **reverse** an item as `min + max − answer`;
- **compare** with the two band boundaries;
- **cross-check:** clear disagreement means inconclusive.

All four are fixed and fully specified, which is what makes the engine deterministic
and testable.

### Numbers a panel might ask for

| Figure | Value | Where it comes from |
|---|---|---|
| Scoring tests | 18; 183 tests in total, all passing | `flutter test` |
| Deliberate bugs caught by the tests | 2 of 2 | Removing reverse scoring; moving a boundary by one |
| SI-R total for all-zero answers | 8 (items 2 and 4 reversed) | `test/scoring_test.dart` |
| SI-R total for all-4 answers | 84 | same |
| Real results currently presentable | 0. Every real result has `evidenceChecked` false | same |

### The hardest question a panel could ask, and the honest answer

**"Why should we trust your scoring code?"**

- It is small, has no randomness, and is tested on an instrument small enough to score
  by hand.
- The tests were themselves checked: when bugs were added on purpose, the tests
  failed.

**The honest limit:** a score is only as right as the structure it adds up. Today the
OCI-R subscale key is unverified, and the SI-R key comes from trial protocols, not
the original paper. If either is wrong, the code will add up the wrong items
correctly. That is why every result carries `evidenceChecked`, why it is false for
every real result today, and why the app must not show a result until it is true.

**A likely follow-up: "What if someone skips a question?"** The engine refuses to
score. It does not guess. Whether either instrument has a published rule for
missing answers is an open question for the team.

---

## Before Stage 3: two questions to settle first (10 Dec 2026)

No Stage 3 code has been written. These two questions decide whether, and how, it
should be.

### Missing answers: decided

**DECIDED (team, 10 Dec 2026):** the engine keeps refusing an incomplete
questionnaire, and no prorating rule is invented. This matters more than it looks,
because of the next question.

### DECISION NEEDED: adaptive questioning against full-scale cut-offs

*Not decided. The team will decide. This section only sets out the options.*

**The problem.** Every cut-off band is defined on a **full-scale sum**: 15 items for the
OCI-OCD, 23 for the SI-R. The adaptive engine in `CLAUDE.md` is meant to stop after
about 6–8 items. So by design the person will **not** have answered the full scale. An
IRT ability estimate (θ) is not on the same scale as a sum-score cut-off. Comparing one
to the other would be wrong, and nothing on the screen would show the error.

There is a second problem underneath:

- **Neither scale is one-dimensional.** The SI-R has three factors; Wilson et al.
  (2023) confirm them and found two must covary. The OCI-OCD spans five symptom
  dimensions.
- **Six to eight items cannot cover them.** Some subscales would get one item or
  none, so subscale scores could not be computed.
- **Standard adaptive testing estimates a single θ**, which assumes one dimension.
  Multidimensional IRT exists, but needs far more calibration data.

| Option | What it does | For | Against |
|---|---|---|---|
| **(a) Estimate the full-scale score** | From the answered items, estimate the expected full-scale sum, with an error, and compare that to the bands. Abstain whenever the error interval crosses into another zone. | Keeps the validated bands. Keeps the questionnaire short. Abstention handles the uncertainty honestly. | Needs calibrated item parameters for every item. Without them the estimation error is unknown and cannot be stated. The bands were validated on administered full scales, not estimated ones, so screening accuracy on estimated scores is unknown. Near a boundary, many results will come out inconclusive. The result must be labelled "estimated". |
| **(b) IRT orders, no band** | Use IRT only to choose and order questions, score what was answered, and label it a partial score with **no** band. | Never compares unlike scales. Honest by construction. Still shorter. | The questionnaire channel then gives no screening result at all, only a descriptive number. Still needs item parameters to order the questions. "Partial score" is hard for a user to interpret. |
| **(c) Full scale, no adaptation** | Ask all 15 + 3 OCI-R items and all 23 SI-R items. | The validated instruments exactly as published. The bands apply directly. No item parameters needed. Already built and tested (Stage 2). | Drops the adaptive engine that the project design and `CLAUDE.md` describe, which changes the Module 5 deliverable. Longer for the user. |
| **(d) A published short form** | Administer a validated short version with its **own** published cut-offs: the SI-R9 or SI-R3 (Sarvestani et al., 2025); the OCI-4 (Abramovitch et al., 2021). | Fewer questions without any estimation. Each has its own validation and cut-offs. No IRT parameters needed at run time. | A different instrument from the one validated at full length. Its items and cut-offs have **not** been checked here. The OCI-4 is not the same scope as the OCI-OCD decision. The SI-R9 paper is not open access. Not adaptive. |

The options can combine. For example, (c) or (d) could be used in the app, with the
adaptive mechanism shown separately, offline, as a simulation. Whether any version of
(a) or (b) is possible depends on the next section.

### Stage 3 prerequisite: are there published IRT item parameters?

**Short answer: for the OCI-R, no. For the SI-R, IRT studies exist, but whether they
publish usable item parameters is unknown until their full texts are read. No
parameters were generated, and no classical statistic was used as a substitute.**

**How the search was done (10 Dec 2026):**

- **PubMed queries, through the NCBI E-utilities API:**
  - `"Saving Inventory" AND ("item response" OR Rasch OR "graded response")`;
  - the same for `"Obsessive-Compulsive Inventory"` / `OCI-R`, adding
    `"differential item functioning"`;
  - `hoarding AND ("item response theory" OR Rasch OR "computerized adaptive")`.
- **Web searches** for IRT, Rasch and graded response model studies of each instrument.
- **Each candidate** was checked from its abstract or full text, where accessible.

**OCI-R: no published item parameters found.**

- **PubMed has no IRT, Rasch or graded-response study of the OCI-R.**
- **The only IRT use found** is Abramovitch, A., Abramowitz, J. S., & McKay, D. (2021).
  *The OCI-4: An ultra-brief screening scale for obsessive-compulsive disorder.*
  Journal of Anxiety Disorders, 78, 102354. Read from the full text: "As a confirmatory
  step in the item selection process we applied item response theory (IRT) using the
  program jMetrik … we chose the basic Rasch model". **It publishes no item parameter
  table.** Its seven tables report samples, correlations, norms, test–retest, accuracy
  and treatment change. Not usable.
  - **A side-finding.** The same paper names OCI-R items 8 (checking), 3 (ordering),
    11 (washing) and 18 (obsessing). All four match our encoded subscale key. That is
    secondary support for 4 of the 18 items, not verification.
- **Related studies that are not the OCI-R, so not usable:**
  - Griffin et al. (2018), Assessment 25, 56–68: the Five-Factor Obsessive-Compulsive
    Inventory, a personality measure;
  - a children's parent-report version (ChOCI-R), reported in a secondary summary and
    not checked.

**SI-R: two IRT studies exist; whether their parameters are usable is unknown.**

- **Sarvestani, S., David, J., Nedeljkovic, M., Norberg, M. M., & Moulding, R. (2025).**
  *Development of a short and an ultra-brief version of the Saving Inventory-revised
  (SI-R) for assessing hoarding severity: The SI-R9 and the SI-R3.* Journal of
  Psychiatric Research, 182, 177–185. doi:10.1016/j.jpsychires.2024.12.026.
  PMID 39813962.
  - **From the PubMed abstract:** IRT and CFA in "a non-selected sample of 2890
    individuals and a clinical HD sample of 200".
  - **Not stated in the abstract:** the IRT model, and whether item parameters are
    tabulated.
  - **Full text:** not open access, so not read.
- **Timpano, K. R., Goodman, Z. T., Kushner, M. L., Hudiburgh, S. E., Rodriguez, C. I.,
  & Grisham, J. R. (2023).** *Using item response theory to investigate potential gender
  bias in hoarding symptoms.* Journal of Obsessive-Compulsive and Related Disorders,
  37, 100788. doi:10.1016/j.jocrd.2023.100788. Authors, journal, volume, article
  number and DOI confirmed from Crossref; the middle initials come from a secondary listing.
  - **From secondary summaries:** an IRT test for gender bias, run by subscale, in a
    clinical sample (N = 255) and a community sample (N = 719).
  - **Full text:** not accessible, so not read.
- **Even if these papers publish parameters,** they are probably **per subscale**
  (three separate scales), on Australian and US samples. They may not suit a single
  adaptive test across the SI-R.

**To settle it:** the team obtains both full texts, for example through the SZABIST
library, and checks for a table of discrimination and threshold parameters for all
23 items.

**If no usable parameters exist, the honest options are:**

1. **Provisional parameters, clearly labelled uncalibrated**, used only to show the
   mechanism working. They must never drive a result shown to a user. The risk is a
   demo that looks finished; the code would have to make that impossible.
2. **A rule-based branching questionnaire** instead of IRT. Branching *within* an
   instrument skips items, which brings back the full-scale cut-off problem above.
   Branching *between* instruments does not: brief questions decide whether to give
   the OCI-R, the SI-R or both, and each is then given in full.
3. **The full scale, no adaptation** (option (c) above).

**A possible mixed outcome:** if the SI-R parameters turn out usable and the OCI-R
still has none, only the SI-R could be adaptive. The OCI-R would stay full length.

---

## Stage 3: no adaptation within an instrument (10 Dec 2026)

### What was decided

**1. No IRT adaptive administration within an instrument.** Any one of these reasons
would be enough; together they make a validated adaptive administration impossible
with these scales:

- **No IRT item parameters have been published for the OCI-R.** For the SI-R, the two
  IRT studies could not be read (see "Before Stage 3").
- **Both scales are multidimensional.** The SI-R has three factors and the OCI-OCD
  covers five dimensions. Standard adaptive testing assumes one.
- **The cut-off bands are defined on full-scale sums.** An answered subset, or an IRT
  ability estimate, is not on that scale.

**2. The OCI-4 is not used as a triage gate.** Three reasons, from the team, 10 Dec 2026:

- **It would miss about 1 in 4 people with OCD.** Its sensitivity is .75, so roughly a
  quarter of people with OCD would be screened out at step 1 and never reach the full
  scale. This app exists to reach people who do not know they need help. Losing a
  quarter of them to save fourteen questions is the wrong trade.
- **It was never validated on its own.** The authors state it was validated only
  embedded in the full OCI-R, and that it "remains to be seen whether the results …
  generalize to situations in which the OCI-4 is administered as a stand-alone
  instrument". A gate is exactly that untested use.
- **Its samples do not match our users.** "The clinical samples were primarily White
  Americans"; our users are in Pakistan.

**3. Instead, on the OCD side:**

- the **full OCI-R is always given**;
- the **OCI-4 is scored from the same answers**, as a secondary indicator alongside the
  OCI-OCD. This is its validated, embedded use, and costs no extra questions;
- if the OCI-OCD and the OCI-4 clearly disagree, the OCD result is **inconclusive**,
  like any other channel disagreement.

**4. Hoarding stays on the full SI-R.** When the team has the full text of Sarvestani et
al. (2025), the same test applies to the SI-R3 and SI-R9:

- if a form's sensitivity is below about .90, it is not used as a gate either;
- instead it is scored from the full SI-R answers, as a secondary indicator.

### What was built

| Part | Change |
|---|---|
| `oci_r.json` | The OCI-4 is defined as OCI-R items 3, 8, 11 and 18, with the band ≤ 3 / ≥ 4 from the paper's explicit "4 … at or above", and its sensitivity, specificity and limitations recorded. `crossCheckScore` is set to the OCI-4. |
| `instrument.dart` | A composite can now be a list of items as well as whole subscales. An instrument can name a `crossCheckScore`. |
| `scoring.dart` | `checkedPrimary` gives the primary result already checked against the instrument's own cross-check. For the OCI-R: the OCI-OCD, checked against the OCI-4. |
| Tests | The OCI-4 items, band and source; item composites and their validation; an OCI-OCD-positive, OCI-4-negative answer pattern comes out inconclusive; an agreeing pattern keeps its result. 189 tests in total. |

**Still for the team:** when entering the OCI-R text, confirm that items 3, 8, 11 and
18 match the wording printed in the OCI-4 appendix. The OCI-4 is only the same scale
if they do.

### What this costs, stated plainly

- **The OCI-4 is not independent evidence.** Its four items are 4 of the OCI-OCD's 15.
  It is therefore used only to *withhold* a result, never to make one more confident.
- **Some people with OCD will get "inconclusive".** The OCI-4 misses about a quarter of
  OCD cases, so some people whose OCI-OCD is positive will have an OCI-4 below 4.
  Their result becomes inconclusive rather than positive. How often this happens is
  **unknown**: it depends on how the two scores move together, and no data on that
  has been read. Inconclusive is never worded as reassurance, and the person still
  sees the self-support route. It is still a real cost.

### Where adaptation lives now

The proposal promised adaptive administration. **We deliver adaptation between
instruments and in follow-up, not within an instrument, because within-instrument
adaptation cannot be done validly with these scales.** What adapts:

1. **Which instruments a user is given**, so nobody answers all 41 items without a
   reason.
2. **Which behavioural tasks follow**, chosen by the questionnaire result.
3. **Which self-support content and explanations are shown.**

**None of these three is built yet.** They are the remaining Module 5 work and later
stages. The questionnaire itself is now fixed and full length, which is what keeps it
the validated instrument. IRT stays as future work. It can be demonstrated with
clearly labelled uncalibrated parameters, and calibrated once the app has collected
its own response data. A search for open item-level datasets that could support
calibration sooner is under way.

### Alternatives considered and why they were rejected

| Alternative | Why not |
|---|---|
| IRT adaptive testing within the OCI-R or SI-R | No published parameters for the OCI-R; both scales multidimensional; cut-offs defined on full-scale sums. |
| OCI-4 as a triage gate | Misses about 1 in 4 people with OCD; never validated stand-alone; samples mostly White American. |
| Ignoring the OCI-4 entirely | It costs nothing to score from answers already given, and it is a published cross-check. |
| Using the OCI-4 as extra evidence for a positive | It shares 4 of the OCI-OCD's 15 items, so it would count the same answers twice. |

### Numbers a panel might ask for

| Figure | Value | Where it comes from |
|---|---|---|
| OCI-4 items | OCI-R items 3 (ordering), 8 (checking), 11 (washing), 18 (obsessing) | Abramovitch et al. (2021) |
| OCI-4 cut-off | "4 … at or above"; band ≤ 3 / ≥ 4 | same |
| OCI-4 sensitivity / specificity | .75 / .84 (vs non-clinical), .71 (vs anxiety disorders) | same |
| OCI-4 AUC | .86 (vs non-clinical), .76 (vs anxiety disorders) | same |
| Items asked for OCD | 18, always | Team decision, 10 Dec 2026 |
| Sensitivity threshold for using any short form as a gate | about .90 | Team decision, 10 Dec 2026 |
| Tests | 189, all passing | `flutter test` |

### The hardest question a panel could ask, and the honest answer

**"Your proposal promised an adaptive, IRT-driven questionnaire. Where is it?"**

We found it could not be done validly with these instruments:

- there are no published IRT item parameters for the OCI-R;
- both scales measure several things at once;
- every published cut-off is for the full-length sum.

An adaptive version would compare an estimate against a threshold it was never
validated for, and the error would be invisible to the user. So the questionnaire
stays the full, validated instrument. The adaptation moves to where it can be done
honestly: which instruments a user gets, which tasks follow, and what support is
shown. Those parts are not built yet. IRT remains future work, to be calibrated on
the app's own data.

**A likely follow-up: "Why not just use the 4-item short form to save time?"** It would
miss about one in four people with OCD, it was never validated on its own, and it
was validated mostly on White American samples. So we score it from the full answers
as a cross-check instead.

---

## Stage 3: OCI-R IRT calibration, for the demonstration only (10 Dec 2026)

### What was built

A graded response model (GRM) for the 18 OCI-R items, calibrated on **1,185 real
respondents** from two openly licensed English-language datasets:

- **Scholl et al. (2022)**, PLOS Biology, S2 Data: n = 795, CC BY 4.0;
- **Henstridge et al.**, University of Edinburgh DataShare, doi:10.7488/ds/7661:
  n = 390, CC BY 4.0.

The datasets, their licences and checksums are documented in `docs/DATA.md`.

| File | What it does |
|---|---|
| `ml/irt/fetch.py` | Downloads both datasets into `ml/data/irt/` (git-ignored) and checks each against a pinned SHA-256 |
| `ml/irt/grm.py` | The model, fitted by marginal maximum likelihood (EM over 61 quadrature points). Edinburgh is a second group with its own mean and SD; Scholl fixes the scale at N(0, 1). Standard errors come from the observed information matrix |
| `ml/irt/diagnostics.py` | Polychoric correlations, exploratory factor analysis (principal axis, promax), parallel analysis, S-X2 item fit, Yen's Q3 local dependence, reliability |
| `ml/irt/calibrate.py` | Runs everything and writes the outputs, with provenance: datasets, licences, citations, date, script checksums, versions and the exact command |
| `ml/irt/robustness_mendeley.py` | A separate check on the Mendeley n = 5,062 set, **never pooled** |
| `ml/irt/output/oci_r_grm_parameters.json` | The parameters, with standard errors and attribution. Marked `"screening_use": false` |
| `ml/irt/output/oci_r_calibration_diagnostics.json` | Every diagnostic below, item by item |

Reproduce with:

```
python ml/irt/fetch.py && python ml/irt/calibrate.py --data ml/data/irt --out ml/irt/output --replications 100 --seed 20261210
```

The run is deterministic: a second run produced identical parameters.

### What the parameters are for, and what they are not

**They power the IRT demonstration only.** The screening result does not change: the
full OCI-R, the sum score, the published bands. The cut-offs are defined on full-scale
sums, and each subscale has only three items.

**The separation is enforced in code, not just written down:**

- **A screening zone can only come from the scoring engine.** `Screen` (the only type
  that carries negative, inconclusive or positive) has a **private constructor**, so it
  can only come from `ScoreSheet`, which sums a complete set of answers. No θ estimate
  or predicted score can become a result.
- **Tests fail if the separation weakens** (`test/screening_separation_test.dart`):
  - the scoring library imports anything outside itself;
  - any IRT parameter is bundled into the app;
  - the parameters file stops saying it is for demonstration only, or loses its
    attribution.

### Is 1,185 respondents enough for 18 items with 5 categories? Checked, not assumed

| Check | Result |
|---|---|
| Every response category used often enough | Yes. The rarest item-category cell (item 10, "extremely") has 33 responses; the median cell has 211 |
| Parameter recovery: 100 simulated datasets of n = 1,185, generated from the fitted values, each refitted | 100 of 100 refitted |
| Discriminations (a) | Typical error (RMSE) 0.09, worst 0.16, at most 7.6% of the value. Bias at most 0.03 |
| Category boundaries (b) | Typical error 0.08. The worst is 0.35, for the most extreme boundary (item 1's top category, far out at b ≈ 4.4, where few people answer). Bias at most 0.03 |
| Are the reported standard errors honest? | Yes. The spread of the recovered estimates matches the standard errors (ratio 0.98 for a, 1.00 for b) |

**Answer: yes, for this model.** 1,185 respondents recover the parameters well. The
least precise values are the top boundaries of rarely used "extremely" categories,
and their larger standard errors say so.

This recovery study assumes the model is true. Whether the model itself fits is the
next section.

### How well the model fits

| Check | Result | What it means |
|---|---|---|
| Convergence | 183 EM iterations; information matrix positive definite (smallest eigenvalue 3.4) | A proper maximum; standard errors well defined |
| Item fit (S-X2) | No item misfits at p < .01; largest RMSEA 0.017 | Each item behaves as the model expects |
| Marginal reliability | 0.915 | High, but see local dependence below |
| Edinburgh group vs Scholl | Mean +0.52 (SE 0.07), SD 1.06 (SE 0.05) | The sample that includes people with OCD sits half a standard deviation higher, as it should |
| Each dataset fitted alone, compared with the pooled fit | Discriminations correlate .96 (Scholl) and .87 (Edinburgh, the smaller sample). Boundaries correlate .99 for both | The two samples tell the same story |
| Robustness check, Mendeley n = 5,062 (not pooled) | Discriminations correlate .88, boundaries .98 | A different, multilingual population gives a similar picture |
| **Local dependence (Q3)** | **Items in the same subscale: mean residual correlation 0.31. Items in different subscales: −0.09. 15 of the 18 same-subscale pairs are flagged; no cross-subscale pair is** | **The single-trait model is a simplification** |

**The plain consequence.** The OCI-R has one strong general factor: the first
eigenvalue is 5.6 times the second. But the three items within each subscale share more
than the general trait. A one-trait model treats those three items as independent
evidence. So it probably **overstates the discriminations and the precision** of a θ
estimate, and the 0.915 reliability is an upper bound.

The right model is a bifactor GRM: one general factor plus six subscale factors. That
is the next step if IRT moves beyond a demonstration. For the demonstration, the
one-trait GRM is acceptable, provided it is labelled for what it is.

### The OCI-R subscale key, tested on real responses

Two tests, run on the pooled data and on each dataset alone:

1. **Item-rest:** each item must correlate more with the rest of its own keyed subscale
   than with any other subscale's total.
2. **Factor analysis:** six factors, principal axis on polychoric correlations, promax
   rotation. Each item's largest loading must fall on its keyed subscale's factor, and
   the six subscales must land on six different factors.

| Data | Item-rest agrees | Factor analysis agrees | Six subscales on six distinct factors |
|---|---|---|---|
| Pooled, n = 1,185 | 18 of 18 | 18 of 18 | Yes |
| Edinburgh, n = 390 | 18 of 18 | 18 of 18 | Yes |
| Scholl, n = 795 | 17 of 18 | 16 of 18 | Yes |

**The two exceptions,** both in the Scholl community sample only:

- **Item 1 (hoarding):** agrees by item-rest (.43 against .42 for obsessing), but loads
  weakly in the factor analysis.
- **Item 2 (checking):** correlates slightly more with ordering (.44) than with the
  rest of checking (.40).

With only two other items per subscale, these comparisons are noisy, and both items
agree in the pooled and Edinburgh data.

**Conclusion.** This is a third, independent, empirical check of the key, and it is
much stronger than the other two. The OCI-R subscale key is now marked `secondary`
in `oci_r.json`, supported by:

- the OCI-4 paper (4 items);
- the Edinburgh data dictionary (18 items);
- this factor analysis (18 items).

It is still **not** `paper`. The team must check it against Foa et al. (2002) before
it counts as verified.

### Hoarding stays non-adaptive: where we looked

No open item-level SI-R data was found anywhere. If a panel asks "did you look?",
these were searched on 10 Dec 2026:

| Where | How | Found |
|---|---|---|
| PubMed | NCBI E-utilities: `"Saving Inventory" AND ("item response" OR Rasch OR "graded response")`; `hoarding AND ("item response theory" OR Rasch OR "computerized adaptive")` | Two IRT studies (Sarvestani et al., 2025; Timpano et al., 2023); no data |
| DataCite (indexes Zenodo, figshare, Mendeley Data, Dryad, many university repositories) | API search for datasets: `"Saving Inventory"`, `"SI-R" hoarding` | Nothing relevant |
| Zenodo | API: `"Saving Inventory"` | Nothing |
| Harvard Dataverse | API: `"Saving Inventory"` | Nothing |
| figshare | API: `"Saving Inventory"`, `"Saving Inventory-Revised"`, `hoarding SI-R` | Papers only, plus one summary table from a COVID-19 hoarding study; no item data |
| Item Response Warehouse (Stanford) | Full catalogue searched for "hoard" and "saving inventory" | No SI-R dataset (it has six OCI-R ones) |
| OSF | Web search only; OSF's own search API returned nothing usable | Nothing |
| Kaggle | Web search | Nothing |
| Papers' data-availability statements | Kellman-McFarlane et al. 2019 (PMC full text), Wilson et al. 2023 (repository PDF) | No data offered |
| | Sarvestani et al. 2025, Timpano et al. 2023 | Full text not accessible |

So the hoarding side stays non-adaptive. That is now an evidenced finding, not an
assumption.

### What "inconclusive" now says in the app

The app had no result wording before this step. It is now in
`lib/scoring/result_wording.dart`, used for every result, and tested. Holding a
positive OCI-OCD back to inconclusive is only acceptable if inconclusive is not a dead
end, so it reads:

> **We could not call this result**
>
> Your answers fall in a range where the published research does not agree, so
> MindPath AI will not say whether they point to OCD or not. This does not rule anything
> out. If you are worried about how you feel, please speak to a doctor, psychologist or
> counsellor. This is a preliminary screening, not a medical diagnosis.

When two measures disagree (for example the OCI-OCD and the OCI-4), the first sentence
becomes: "Two measures taken from your answers point in different directions, so …".

The tests require every inconclusive message to say:

- it could not be called;
- it does not rule anything out;
- to speak to a doctor, psychologist or counsellor.

They also forbid "try again" and "later". The negative message says "this does not
rule anything out" too, so no result ever reads as reassurance.

### Alternatives considered and why they were rejected

| Alternative | Why not |
|---|---|
| Pooling the Mendeley n = 5,062 set into the calibration | 13 survey languages, physically active adults, and an unexplained "_M" suffix. Used only as a robustness check |
| Using the Chinese, French and Italian datasets | Translations of the OCI-R; their parameters need not carry over to the English version |
| Installing R and `mirt`, or a Python IRT package | R is not installed, and no IRT package is pinned in the repo. A hand-written estimator is checked by the recovery study instead: it recovers known parameters, and its standard errors match the observed spread |
| A bifactor model now | The right next step, but it was out of scope for a demonstration-only calibration. The one-trait model's limits are reported above instead |
| Using the calibrated parameters for screening | The bands are defined on full-scale sums; the model is a simplification; the samples are not our users. Blocked in code |

### Numbers a panel might ask for

| Figure | Value | Where it comes from |
|---|---|---|
| Calibration sample | 1,185 (Scholl 795, Edinburgh 390) | `ml/irt/output/oci_r_grm_parameters.json` |
| Discriminations a | 0.91 to 2.36 (largest SE 0.15) | same |
| Category boundaries b | −1.58 to 4.36 (largest SE 0.33) | same |
| Marginal reliability | 0.915 (an upper bound; see local dependence) | `oci_r_calibration_diagnostics.json` |
| Recovery, 100 replications | a: RMSE median 0.09, max 0.16; b: median 0.08, max 0.35 | same |
| Q3, same-subscale vs cross-subscale | 0.31 vs −0.09 | same |
| Subscale key agreement (pooled) | 18 of 18 on both tests | same |
| Mendeley robustness correlation | a .88, b .98 | `ml/irt/output/robustness_mendeley.json` |
| Tests | 198 in total, all passing | `flutter test` |

### The hardest question a panel could ask, and the honest answer

**"You wrote your own IRT estimator. Why should we trust it?"**

- **It recovers known values.** We simulated 100 datasets from known parameters, at
  our exact sample size, and it got them back with small error and almost no bias.
- **Its error bars are honest.** The standard errors it reports match how much the
  estimates actually vary across those 100 runs.
- **It agrees with itself across samples.** Fitting each dataset separately, and a
  third independent dataset of 5,062 people, gives very similar parameters.

**What it does not prove:** that the model is right. Local dependence shows the OCI-R
is not a single trait. That is why these parameters drive a labelled demonstration and
never a screening result, and the code enforces that.
