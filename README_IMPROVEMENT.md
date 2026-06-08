# README Improvement

## Project

This branch implements a small course-project improvement for:

CompGS: Smaller and Faster Gaussian Splatting with Vector Quantization, ECCV 2024.

The experiment compares only two groups:

- Baseline CompGS: the official quantization schedule.
- Improvement A: staged k-Means quantization.

Improvement B and the combined A+B setting are intentionally not implemented in this branch.

## Method Motivation

The original training script switches the k-Means reassignment frequency with a fixed rule during training. This can apply frequent cluster reassignment before the Gaussian representation is stable enough, especially in small or resource-limited reproductions.

Improvement A delays quantization until a warm-up iteration and then uses a staged reassignment interval:

- warm-up stage: skip K-Means quantization to avoid disturbing early geometry formation;
- quantized stage: trigger K-Means reassignment every `--quant_stage_freq` iterations;
- baseline fallback: when `--use_staged_quant` is not passed, the original fixed schedule is preserved.

The falsifiable hypothesis is:

If fixed k-Means reassignment is replaced by warm-up staged reassignment, then the improved model may match or exceed baseline quality under the same scene and training budget by reducing early quantization disturbance.

## New Arguments

The new options are added to `train_kmeans.py`:

- `--use_staged_quant`: enables Improvement A.
- `--quant_warmup_iter`: first iteration where staged quantization is allowed.
- `--quant_stage_freq`: base reassignment frequency for the final staged phase.

When `--use_staged_quant` is not passed, the baseline behavior is preserved.

## Reproduction Commands

Edit these variables for your dataset and output folders before running:

```shell
DATASET=/path/to/dataset/tandt/train
BASE_CKPT=output/exp_001_noquant/tandt/train/chkpnt15000.pth
BASE_OUT=output/baseline/tandt/train
IMPROVED_OUT=output/staged_quant/tandt/train
```

Baseline CompGS:

```shell
python train_kmeans.py -s "$DATASET" -m "$BASE_OUT" --start_checkpoint "$BASE_CKPT" --kmeans_ncls 4096 --kmeans_ncls_sh 512 --kmeans_ncls_dc 4096 --kmeans_st_iter 15000 --kmeans_iters 10 --total_iterations 30000 --quant_params sh dc rot scale --kmeans_freq 100 --opacity_reg --lambda_reg 1e-7 --max_prune_iter 20000 --eval
```

Improvement A, staged quantization:

```shell
python train_kmeans.py -s "$DATASET" -m "$IMPROVED_OUT" --start_checkpoint "$BASE_CKPT" --kmeans_ncls 4096 --kmeans_ncls_sh 512 --kmeans_ncls_dc 4096 --kmeans_st_iter 15000 --kmeans_iters 10 --total_iterations 30000 --quant_params sh dc rot scale --kmeans_freq 100 --use_staged_quant --quant_warmup_iter 15000 --quant_stage_freq 100 --opacity_reg --lambda_reg 1e-7 --max_prune_iter 20000 --eval
```

Rendering and metrics:

```shell
python render.py -m "$BASE_OUT" --skip_train --load_quant
python metrics.py -m "$BASE_OUT"
python render.py -m "$IMPROVED_OUT" --skip_train --load_quant
python metrics.py -m "$IMPROVED_OUT"
```

Minimal local toy-scene commands used for the submitted experiment:

```powershell
$env:GS_SYNTHETIC_INIT_POINTS='2000'; conda run -n gsplat python train_kmeans.py -s 'C:\Users\27884\Desktop\SLAM2\data\toy_synthetic\toy_blocks' -m 'output\final_minimal\toy_blocks_baseline' --kmeans_ncls 64 --kmeans_ncls_sh 32 --kmeans_ncls_dc 64 --kmeans_st_iter 50 --kmeans_iters 1 --total_iterations 120 --quant_params sh dc rot scale --kmeans_freq 10 --eval --white_background --resolution 1 --data_device cpu
```

```powershell
$env:GS_SYNTHETIC_INIT_POINTS='2000'; conda run -n gsplat python train_kmeans.py -s 'C:\Users\27884\Desktop\SLAM2\data\toy_synthetic\toy_blocks' -m 'output\final_minimal\toy_blocks_staged' --kmeans_ncls 64 --kmeans_ncls_sh 32 --kmeans_ncls_dc 64 --kmeans_st_iter 50 --kmeans_iters 1 --total_iterations 120 --quant_params sh dc rot scale --kmeans_freq 10 --use_staged_quant --quant_warmup_iter 50 --quant_stage_freq 10 --eval --white_background --resolution 1 --data_device cpu
```

On Windows PowerShell, the helper script `run_baseline_vs_staged.ps1` runs the same two groups and writes logs under `logs/`:

```powershell
.\run_baseline_vs_staged.ps1 `
  -Dataset "D:\datasets\tandt\train" `
  -BaseCheckpoint "output\exp_001_noquant\tandt\train\chkpnt15000.pth"
```

On Linux or Git Bash, `run_baseline_vs_staged.sh` provides the same workflow. Override paths with environment variables:

```shell
DATASET=/path/to/dataset/tandt/train BASE_CKPT=/path/to/chkpnt15000.pth bash run_baseline_vs_staged.sh
```

## Experiment Logs

Store raw outputs in:

- `output/final_minimal/toy_blocks_baseline/`
- `output/final_minimal/toy_blocks_staged/`
- `output/final_minimal/toy_rings_baseline/`
- `output/final_minimal/toy_rings_staged/`

Store metric tables in:

- `deliverables/metrics.csv`
- `output/final_minimal/*/results.json`

Store comparison images in:

- `deliverables/comparison_images/`

Suggested table columns:

```text
scene,method,psnr,ssim,lpips,train_time_min,peak_vram_mb,render_fps,notes
```

## Environment

Exact environment used for the local final run:

- Python version: 3.10 in the `gsplat` conda environment
- CUDA version: CUDA 11.8 runtime through PyTorch
- PyTorch version: 2.1.2+cu118
- GPU: NVIDIA RTX 4060 Laptop GPU, 8 GB VRAM class
- Dataset: locally generated toy synthetic scenes, `toy_blocks` and `toy_rings`
- Initial point count: `GS_SYNTHETIC_INIT_POINTS=2000`
- Training budget: 120 iterations per run

## AI Usage Statement

AI tools were used to interpret the assignment, identify a feasible minimal CompGS comparison, add the staged quantization switch, and draft this reproduction README. All reported experimental numbers must come from real local runs.
