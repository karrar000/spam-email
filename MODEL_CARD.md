# Model Card: TF-IDF + Logistic Regression Spam Detector

## Model Details

- **Name**: `tfidf_logreg_baseline`
- **Type**: Linear text classification pipeline (TF-IDF vectorizer + Logistic Regression with Platt scaling calibration).
- **Version**: `0.1.0`
- **Framework**: `scikit-learn`
- **License**: MIT

## Intended Use

- **Task**: Binary SMS/Email spam classification.
- **Out of Scope**: Real-time deployment without domain adaptation and recalibration for modern email/SMS distributions (the training corpus is from 2002–2003).

## Training Data

- **Source**: SpamAssassin Public Corpus (~5,300 deduplicated and Jaccard-deduplicated messages).
- **Split**: Temporal split (train <= 2002-08-30). Bogus/missing dates assigned to train.
- **Old Prior (Training/Validation)**: 21.3% spam.

## Evaluation Summary

Evaluated on the test split (1,059 messages: 1,022 ham, 37 spam) after shingle-based near-duplicate removal (Jaccard >= 0.80) to prevent cross-split leakage. Detailed results are documented in [docs/evaluation.md](docs/evaluation.md).

- **Deployed Operating Point (Threshold = 0.3940)**:
  - **Recall**: **0.9730** (36/37) [95% CI: 0.9189, 1.0000]
  - **FPR**: **0.0323** (33/1,022) [95% CI: 0.0225, 0.0431]
  - **PR-AUC**: **0.9485**
- **hard_ham Sub-population**:
  - **FPR**: **34.48%** (10/29) [95% CI: 0.1724, 0.5172]
- **Latency**:
  - **p95 CPU Latency**: **5.4 ms** (2-core CPU serving budget < 100 ms).

## Limitations & Prior Shift

- **FPR Target Violation**: The target constraint of FPR <= 1% was not met in deployment due to validation-to-test prior shift (21.3% -> 3.5%).
- **hard_ham Sensitivity**: The model struggles with legitimate HTML newsletters and product announcements (FPR = 34.5%).
- **Vintage Data**: Results do not transfer directly to modern spam.

For full analyses including prior shift corrections and duplicate checks, see [docs/evaluation.md](docs/evaluation.md).
