# MindPath AI

### MindPath AI: An Explainable AI System for Preliminary Screening and Self-Support in Obsessive-Compulsive Disorder and Hoarding Disorder

A Flutter mobile app that lets a person privately check whether their pattern of
thoughts or behaviour looks like Obsessive-Compulsive Disorder (OCD) or Hoarding
Disorder, and then gives them a self-support program to start with.

Many people wait years before asking for help, partly because they do not know their
pattern is a recognised condition and partly because of stigma. MindPath AI is meant to
be a private first step.

**MindPath AI performs preliminary screening and self-support. It never diagnoses,
never prescribes, and never tells anyone they are fine.** Every result is labelled
"preliminary screening, not a medical diagnosis".

Final Year Project, BS Artificial Intelligence, Department of Robotics & AI, SZABIST
University Islamabad, Fall 2026.

---

## Scope

Exactly two conditions: **OCD** and **Hoarding Disorder**.

## How it is designed to work

The design combines four independent sources of evidence:

1. **Questionnaire.** An adaptive version of the validated OCI-R (OCD) and SI-R
   (Hoarding) questionnaires, using Item Response Theory to ask fewer questions.
2. **Room photo (Hoarding only).** A vision model rates a photo of the living space on
   the Clutter Image Rating scale (1 to 9).
3. **Free text (optional).** A language model maps what the person writes to symptom
   themes.
4. **Short interactive tasks.** Four brief tasks that record behaviour such as
   re-checking and hesitation.

An explanation layer shows why a result came out as it did (Grad-CAM for photos, SHAP
for text). If the evidence is weak or the sources disagree, the app gives **no score**
and says the result is inconclusive. If crisis language appears, the app shows support
resources and stops the report.

## Current status (P1 Final)

This is a project in progress. What exists today:

| Part | Status |
|---|---|
| App framework, navigation, design system | Built |
| Sign-in, registration, consent, privacy rules | Built (Firebase Authentication and Firestore) |
| Dashboard and assessment screens | Interface only, showing sample data, marked SAMPLE PREVIEW |
| OCI-R and SI-R scoring engine | Not built yet |
| HINDER image data and OCD text corpora | Collected, cleaned, analysed and documented in [`docs/DATA.md`](docs/DATA.md) |
| AI models | **Not trained yet** |
| Therapy, Progress, History, Chatbot | Not built yet; hidden in the app |

## The 12 modules

| # | Module | Phase |
|---|---|---|
| 1 | Application Framework and Workflow Design | P1 Mid |
| 2 | Secure Authentication, Registration and Privacy Management | P1 Mid |
| 3 | Patient Dashboard, Session Management and Accessible UI | P1 Mid |
| 4 | Disorder Dataset Acquisition, Preprocessing and Justification | P1 Final |
| 5 | Research-Based Assessment and Puzzle Engine | P1 Final |
| 6 | Assessment Feature Extraction and Model Input Mapping | P1 Final |
| 7 | Disorder-Specific AI Screening Models | P2 Mid |
| 8 | Explainable AI and Preliminary Assessment Report | P2 Mid |
| 9 | Therapeutic Intervention and Safety Support System | P2 Mid |
| 10 | Progress Tracking and Wellness Profile | P2 Final |
| 11 | Assessment and Therapy History Management | P2 Final |
| 12 | AI Chatbot and Conversational Support | P2 Final |

## Technology

| Technology | Used for |
|---|---|
| Flutter (Dart) | The Android app |
| Firebase Authentication, Cloud Firestore, Security Rules | Accounts and per-user data, each user able to read only their own |
| Python, FastAPI | The planned inference service for the AI models (`backend/`, not built yet) |
| Python, pandas, Pillow, ImageHash, matplotlib | Dataset preparation and analysis (`ml/`) |

## Repository layout

```text
lib/          Flutter app: screens, widgets, theme, routing, services
test/         Automated tests
ml/           Dataset scripts, image analysis and the image train/test split
docs/         Data documentation, architecture, API contract, database schema
docs/viva/    Notes written to explain and defend each decision
backend/      Planned FastAPI inference service (empty)
assets/       Fonts and app logo
```

## Running the app

You need the Flutter SDK and an Android device or emulator.

```bash
flutter pub get
flutter test
flutter run
```

The Android build needs `android/app/google-services.json` from the project's Firebase
console. It is not in this repository.

## Data

Datasets are **not** in this repository. The HINDER image dataset is licensed for
non-commercial use without redistribution rights, so `ml/data/` is git-ignored.
[`docs/DATA.md`](docs/DATA.md) explains where each dataset comes from, how it was
cleaned, its known limitations, and how to rebuild everything with the scripts in `ml/`.

## Disclaimer

MindPath AI gives preliminary screening and self-support. It is not a medical
diagnosis, and it does not replace a doctor, psychologist or therapist. If you are in
crisis, contact your local emergency services.

## Team

- Abdul Momin Abbasi (23108102)
- Waasay Tariq (23108147)
- Samama Zubair (23108141)

Supervisor: Mr. Syed Muhammad Muslim Rizvi

BS Artificial Intelligence, Department of Robotics & AI, SZABIST University Islamabad,
Fall 2026.

---

*MindPath AI — Preliminary screening and self-support.*
