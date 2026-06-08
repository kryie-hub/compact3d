#!/usr/bin/env bash
set -euo pipefail

DATASET=${DATASET:-/path/to/dataset/tandt/train}
BASE_CKPT=${BASE_CKPT:-output/exp_001_noquant/tandt/train/chkpnt15000.pth}
BASE_OUT=${BASE_OUT:-output/baseline/tandt/train}
IMPROVED_OUT=${IMPROVED_OUT:-output/staged_quant/tandt/train}

NCLS=${NCLS:-4096}
NCLS_SH=${NCLS_SH:-512}
NCLS_DC=${NCLS_DC:-4096}
KMEANS_ITERS=${KMEANS_ITERS:-10}
KMEANS_ST_ITER=${KMEANS_ST_ITER:-15000}
MAX_ITERS=${MAX_ITERS:-30000}
KMEANS_FREQ=${KMEANS_FREQ:-100}
QUANT_WARMUP_ITER=${QUANT_WARMUP_ITER:-15000}
QUANT_STAGE_FREQ=${QUANT_STAGE_FREQ:-100}
MAX_PRUNE_ITER=${MAX_PRUNE_ITER:-20000}
LAMBDA_REG=${LAMBDA_REG:-1e-7}

COMMON_ARGS=(
  -s "$DATASET"
  --start_checkpoint "$BASE_CKPT"
  --kmeans_ncls "$NCLS"
  --kmeans_ncls_sh "$NCLS_SH"
  --kmeans_ncls_dc "$NCLS_DC"
  --kmeans_st_iter "$KMEANS_ST_ITER"
  --kmeans_iters "$KMEANS_ITERS"
  --total_iterations "$MAX_ITERS"
  --quant_params sh dc rot scale
  --kmeans_freq "$KMEANS_FREQ"
  --opacity_reg
  --lambda_reg "$LAMBDA_REG"
  --max_prune_iter "$MAX_PRUNE_ITER"
  --eval
)

mkdir -p logs/baseline logs/staged_quant results/figures

python train_kmeans.py \
  "${COMMON_ARGS[@]}" \
  -m "$BASE_OUT" \
  2>&1 | tee logs/baseline/train.log

python train_kmeans.py \
  "${COMMON_ARGS[@]}" \
  -m "$IMPROVED_OUT" \
  --use_staged_quant \
  --quant_warmup_iter "$QUANT_WARMUP_ITER" \
  --quant_stage_freq "$QUANT_STAGE_FREQ" \
  2>&1 | tee logs/staged_quant/train.log

python render.py -m "$BASE_OUT" --skip_train --load_quant 2>&1 | tee logs/baseline/render.log
python metrics.py -m "$BASE_OUT" 2>&1 | tee logs/baseline/metrics.log

python render.py -m "$IMPROVED_OUT" --skip_train --load_quant 2>&1 | tee logs/staged_quant/render.log
python metrics.py -m "$IMPROVED_OUT" 2>&1 | tee logs/staged_quant/metrics.log
