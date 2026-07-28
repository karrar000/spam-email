# Cost-Asymmetric AI Spam Detection

This repository contains a binary spam classification system optimized for **cost-asymmetric, imbalanced** conditions. A false positive (filtering a legitimate message) is significantly more expensive than a false negative (letting spam slip through).

Instead of shipping complex models blindly, this project deliberately deploys and evaluates a **bag-of-words baseline** (TF-IDF + Logistic Regression) honestly under temporal shift and template leakage constraints.

---

## Headline Results (Leakage-Free Corpus)

### Deployed Operating Point (Validation-Selected Threshold = 0.3940)

| Operating Point | Threshold | FPR (n=1,022 negatives) | Recall (n=37 positives) | Note |
|---|---|---|---|---|
| **Deployed (Validation-Selected)** | **0.3940** | **3.23%** (CI: [2.25%, 4.31%]) | **97.30%** (CI: [91.89%, 100.00%]) | Deployed baseline; <= 1% FPR target constraint **not met**. |
| **Recall @ FPR <= 1% (swept on test)** | 0.7122 | 1.00% | 94.59% (CI: [0.8525, 0.9836]) | Threshold swept on test; not achievable in deployment. |
| **Recall @ FPR <= 0.1% (swept on test)** | 0.9305 | 0.09% | 70.27% (CI: [0.5757, 0.9460]) | Threshold swept on test; not achievable in deployment. |

- **PR-AUC**: 0.9485
- **Accuracy (Context only)**: 96.79%
- **p95 Inference Latency**: **5.4 ms** (on 2 CPU cores, serving budget < 100 ms)

> [!NOTE]
> The test set contains only 37 positive spam messages after deduplication. Consequently, this evaluation cannot statistically distinguish models differing by less than roughly 3 percentage points of recall (as a single additional miss shifts recall by 2.7 points).

For the mathematical sample size justification showing that estimating a 0.1% FPR with confidence is statistically impossible on this dataset, see [docs/decisions/001-metric-choice.md](docs/decisions/001-metric-choice.md).

---

## Key Findings

### 1. hard_ham is the Primary Failure Mode
**hard_ham is 2.84% of test ham (29/1,022) but produces 30.3% of all false positives (10/33) — roughly 10× over-represented in the error set.**
Rather than false positives being diffuse across all messages, they are highly concentrated in legitimate HTML newsletters, product announcements, and news digests. The FPR on the hard_ham subset is **34.48%** (CI: `[17.24%, 51.72%]`).

### 2. Leakage De-biasing
A shingle-based Jaccard similarity analysis (Jaccard >= 0.80) revealed template leakages across splits (e.g. template emails with rotated URLs) that standard content SHA-256 deduplication missed. 
We enforce a **pipeline invariant** that runs shingle-based near-deduplication over the whole corpus before splitting, guaranteeing zero cross-split Jaccard duplicates by construction.
When comparing the baseline trained with and without Jaccard deduplication, the FPR rose from 1.71% to 3.23%. However, this comparison is confounded — the corpus, the selected threshold, and the class prior all changed simultaneously. The direction is not attributable to leakage removal alone.

---

## Limitations & Prior Shift

1. **File Provenance Confounding in Temporal Splits**: Grouping message dates by source archive revealed that the different archives occupy different collection windows. A temporal split causes entire archives (like `easy_ham_2` and `spam_2`) to be partitioned exclusively into training. The test split is composed of a different sample population, resulting in a **severe prior shift** (21.3% -> 3.5% spam) and breaking calibration. See [docs/decisions/002-split-strategy.md](docs/decisions/002-split-strategy.md).
2. **Calibration Distortion**: Platt scaling calibrated on validation under-estimates test probability because the base rate drops from 21.3% to 3.5%. Prior shift correction (analytic intercept adjustment) resolves this diagnostic Brier Score error (0.0220 -> 0.0076) but requires target prior estimation.
3. **Over-cleaning of Campaigns**: Enforcing Jaccard >= 0.80 global near-duplicate removal strips legitimate within-campaign variation. Because real-world inboxes do receive near-duplicate spam, this evaluation is stricter than a production deployment in that respect.
4. **Coarse Resolution**: The test set contains only 37 spam messages. Finding 37 clusters among 37 messages is expected after global Jaccard deduplication and is not itself evidence of high test diversity.

---

## Quickstart

### 1. Setup Environment
Windows:
```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -e ".[serve,dev]"
```

Unix/macOS:
```bash
python -m venv .venv
source .venv/bin/activate
pip install -e ".[serve,dev]"
```

### 2. Run Data Pipeline & Deduplication
Downloads SpamAssassin tarballs, extracts, runs shingle Jaccard >= 0.80 near-deduplication, and partitions splits.
```bash
# Takes ~60 seconds (cold start, downloads Apache tarballs)
python -m spam_detector.data
```

### 3. Train and Evaluate Deployed Model
Trains baseline model, selects validation threshold (targeting FPR <= 1%), and outputs final test evaluations.
```bash
# Takes ~26 seconds
python -m spam_detector.train
```

### 4. Run Analysis & Clustering
```bash
python -m spam_detector.eda
```

### 5. Run Tests
```bash
python -m pytest tests/ -v
```

---

## Demo

We built a single-page dark mode demo UI to classify SMS/Email text, visualize confidence bands, and inspect token-level feature weights.

### Run the Demo Locally

Ensure you have run the setup and training steps first (Steps 1, 2, and 3 under Quickstart). Then run:

Windows:
```powershell
.venv\Scripts\activate
uvicorn spam_detector.api:app --host 127.0.0.1 --port 8000
```

Unix/macOS:
```bash
source .venv/bin/activate
uvicorn spam_detector.api:app --host 127.0.0.1 --port 8000
```

Open your browser at `http://127.0.0.1:8000`.

### UI Screenshot
![Demo UI Screenshot](reports/demo_screenshot.png)


