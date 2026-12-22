# project_map 启动脚本：首次自动建 venv / 装 Flask，然后起服务并打开浏览器。
# 注意：本文件必须保存为 UTF-8 with BOM，否则 Windows PowerShell 5.1 会把中文读成乱码。
param(
    [int]$Port = 5178,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$venv = Join-Path $here '.venv'
$py = Join-Path $venv 'Scripts\python.exe'

if (-not (Test-Path $py)) {
    Write-Host '[project_map] 创建 venv…'
    python -m venv $venv
    if (-not (Test-Path $py)) { throw "venv 创建失败：$venv" }
}

& $py -c "import flask" 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host '[project_map] 安装依赖 Flask…'
    $installed = $false
    foreach ($proxy in @('http://127.0.0.1:7897', '')) {
        $pipArgs = @('-m', 'pip', 'install', 'flask', '--disable-pip-version-check')
        if ($proxy) { $pipArgs += @('--proxy', $proxy) }
        & $py @pipArgs
        if ($LASTEXITCODE -eq 0) { $installed = $true; break }
    }
    if (-not $installed) { throw 'Flask 安装失败：检查网络/代理后重试' }
}

$env:PYTHONUTF8 = '1'
$env:PROJECT_MAP_PORT = "$Port"
$url = "http://127.0.0.1:$Port"
Write-Host "[project_map] $url    （Ctrl+C 停止）"

if (-not $NoBrowser) {
    Start-Job -ScriptBlock { param($u) Start-Sleep -Milliseconds 1500; Start-Process $u } -ArgumentList $url | Out-Null
}

& $py (Join-Path $here 'app.py')
