export PYTHONHASHSEED=0
.PHONY: all data train eval eda test lint format typecheck clean

PYTHON ?= python

# Reproduce everything from a clean clone
all: data train eval

# Download and prepare SpamAssassin corpus
data:
	$(PYTHON) -m spam_detector.data

# Run EDA analysis, save plots to reports/eda/
eda:
	$(PYTHON) -m spam_detector.eda

# Train baseline model, select threshold on validation set
train:
	$(PYTHON) -m spam_detector.train

# Evaluate on held-out test set
eval:
	$(PYTHON) -m spam_detector.evaluate --run

# Run test suite
test:
	pytest tests/ -v --tb=short

# Lint and format checks
lint:
	ruff check src/ tests/

format:
	ruff format --check src/ tests/

typecheck:
	mypy src/

# Remove generated artifacts
clean:
	rm -rf data/raw/ data/processed/ models/ reports/
