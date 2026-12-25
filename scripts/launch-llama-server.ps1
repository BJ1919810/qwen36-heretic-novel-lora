<#
  launch-llama-server.ps1 —— 启动 Qwen3.6-35B-A3B Heretic + 中文 RP/小说去 AI 味 LoRA v4.1
  适用引擎：llama.cpp b13435+（实测 b13710 CUDA 12.4，支持 --moe-cache-fit）
  重要坑位：--lora-scaled 在 Windows 下不能传盘符绝对路径（冒号会破坏 FNAME:SCALE 解析），
            本脚本自动将 WorkingDirectory 切到 LoRA 目录，仅传相对文件名。
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ServerExe,          # 例如: D:\llm\llama-b13710\llama-server.exe

    [Parameter(Mandatory = $true)]
    [string]$ModelPath,          # 例如: D:\models\Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-Q4_K_M.gguf

    [string]$LoraPath = (Join-Path (Split-Path -Parent $PSScriptRoot) "novel-v04-1-best.gguf"),
    [string]$LoraScale = "0.5",  # RP 与小说综合甜点推荐 0.5；可按口味在 0.5~0.8 微调

    [string]$MmprojPath = "",    # 可选：同仓库 mmproj-BF16.gguf（固定放 CPU，不占显存大头）
    [int]$Ctx = 131072,
    [int]$FitTarget = 0,         # 0 = 自动（纯文本 750 / 挂 CPU 视觉头 900）
    [int]$Threads = 6,           # 按物理核心数设置（示例 R5 7600 为 6）
    [int]$Prio = 2,              # 0=normal, 2=high（抗桌面后台抢占）
    [int]$Port = 8082,
    [string]$BindHost = "127.0.0.1",
    [switch]$VerboseLog          # 开启 -lv 5 以在日志中确认 llama_adapter_lora_init 挂载行
)

$ErrorActionPreference = "Stop"

foreach ($p in @($ServerExe, $ModelPath, $LoraPath)) {
    if (-not (Test-Path -LiteralPath $p)) {
        throw "文件不存在: $p"
    }
}
if ($MmprojPath -and -not (Test-Path -LiteralPath $MmprojPath)) {
    throw "视觉头不存在: $MmprojPath"
}

if ($FitTarget -le 0) {
    $FitTarget = if ($MmprojPath) { 900 } else { 750 }
}

$loraDir  = Split-Path -Parent (Resolve-Path -LiteralPath $LoraPath)
$loraName = Split-Path -Leaf $LoraPath

# ⚠️ 启用 --moe-cache-fit 时不要同时传 -ngl / -b / -ub / --n-cpu-moe / --moe-cache-mib
$argList = @(
    "-m", "`"$ModelPath`"",
    "--alias", "qwen36-heretic-novel-v4-1",
    "--parallel", "1",
    "-c", "$Ctx",
    "-fa", "on",
    "--cache-type-k", "q8_0",
    "--cache-type-v", "q8_0",
    "--threads", "$Threads",
    "--threads-batch", "$Threads",
    "--prio", "$Prio",
    "--prio-batch", "$Prio",
    "--jinja",
    "--reasoning", "off",
    "--reasoning-format", "deepseek",
    "--no-reasoning-preserve",
    "--load-mode", "none",
    "--moe-cache-fit",
    "--fit-target", "$FitTarget",
    "--dry-sequence-breaker", "none",
    "--host", $BindHost,
    "--port", "$Port",
    "--lora-scaled", "${loraName}:${LoraScale}"
)

if ($MmprojPath) {
    $argList += @("--mmproj", "`"$MmprojPath`"", "--no-mmproj-offload")
}
if ($VerboseLog) {
    $argList += @("-lv", "5")
}

Write-Host "启动参数：" -ForegroundColor Cyan
Write-Host "  WorkingDir : $loraDir"
Write-Host "  LoRA       : ${loraName}:${LoraScale}"
Write-Host "  Context    : $Ctx (KV q8_0), FitTarget=${FitTarget} MiB"
Write-Host "  Endpoint   : http://${BindHost}:${Port}/"
Write-Host ""

Push-Location -LiteralPath $loraDir
try {
    & $ServerExe @argList
} finally {
    Pop-Location
}
