param(
    [string]$Dataset = "/path/to/dataset/tandt/train",
    [string]$BaseCheckpoint = "output/exp_001_noquant/tandt/train/chkpnt15000.pth",
    [string]$BaselineOutput = "output/baseline/tandt/train",
    [string]$ImprovedOutput = "output/staged_quant/tandt/train",
    [int]$NClusters = 4096,
    [int]$NClustersSH = 512,
    [int]$NClustersDC = 4096,
    [int]$KMeansIters = 10,
    [int]$KMeansStartIter = 15000,
    [int]$MaxIters = 30000,
    [int]$KMeansFreq = 100,
    [int]$QuantWarmupIter = 15000,
    [int]$QuantStageFreq = 100,
    [int]$MaxPruneIter = 20000,
    [string]$LambdaReg = "1e-7"
)

$ErrorActionPreference = "Stop"

New-Item -ItemType Directory -Force -Path "logs/baseline", "logs/staged_quant", "results/figures" | Out-Null

$commonArgs = @(
    "-s", $Dataset,
    "--start_checkpoint", $BaseCheckpoint,
    "--kmeans_ncls", $NClusters,
    "--kmeans_ncls_sh", $NClustersSH,
    "--kmeans_ncls_dc", $NClustersDC,
    "--kmeans_st_iter", $KMeansStartIter,
    "--kmeans_iters", $KMeansIters,
    "--total_iterations", $MaxIters,
    "--quant_params", "sh", "dc", "rot", "scale",
    "--kmeans_freq", $KMeansFreq,
    "--opacity_reg",
    "--lambda_reg", $LambdaReg,
    "--max_prune_iter", $MaxPruneIter,
    "--eval"
)

Write-Host "Running Baseline CompGS..."
python train_kmeans.py @commonArgs -m $BaselineOutput 2>&1 | Tee-Object -FilePath "logs/baseline/train.log"

Write-Host "Running Improvement A: staged quantization..."
python train_kmeans.py @commonArgs -m $ImprovedOutput --use_staged_quant --quant_warmup_iter $QuantWarmupIter --quant_stage_freq $QuantStageFreq 2>&1 | Tee-Object -FilePath "logs/staged_quant/train.log"

Write-Host "Rendering and evaluating Baseline CompGS..."
python render.py -m $BaselineOutput --skip_train --load_quant 2>&1 | Tee-Object -FilePath "logs/baseline/render.log"
python metrics.py -m $BaselineOutput 2>&1 | Tee-Object -FilePath "logs/baseline/metrics.log"

Write-Host "Rendering and evaluating Improvement A..."
python render.py -m $ImprovedOutput --skip_train --load_quant 2>&1 | Tee-Object -FilePath "logs/staged_quant/render.log"
python metrics.py -m $ImprovedOutput 2>&1 | Tee-Object -FilePath "logs/staged_quant/metrics.log"
