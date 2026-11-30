#!/usr/bin/env bash
# Download + unzip lish-moa data into data/. Kaggle auth is injected by the session proxy.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f data/train_features.csv ] && { echo "data/ already present"; exit 0; }
mkdir -p data
curl -fsSL -o data/lish-moa.zip https://www.kaggle.com/api/v1/competitions/data/download-all/lish-moa
python3 -m zipfile -e data/lish-moa.zip data/ && rm data/lish-moa.zip
ls -la data/
