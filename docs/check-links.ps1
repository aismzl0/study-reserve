# 死链自检 / check-links.ps1
# 用途：扫描根目录下所有 .htm/.html，检查 href 与 src 指向的本地文件是否存在。
# 用法：pwsh docs/check-links.ps1
#      pwsh docs/check-links.ps1 -Root "D:\path\to\study-reserve"

param(
    [string]$Root = ''
)
if (-not $Root) {
    if ($PSScriptRoot) { $Root = Split-Path -Parent $PSScriptRoot }
    else { $Root = (Get-Location).Path }
}

$Root = (Resolve-Path $Root).Path
$pattern = '(?:href|src)\s*=\s*["'']([^"'']*)["'']'
$skip = '^(https?:|mailto:|tel:|javascript:|data:|#$|$)'

$files = Get-ChildItem -Path $Root -File | Where-Object { $_.Extension -in '.htm', '.html' }
if (-not $files) {
    Write-Host "[WARN] $Root 下没有 .htm/.html 文件" -ForegroundColor Yellow
    exit 1
}

$bad = 0
$linkCount = 0

foreach ($f in $files) {
    $lines = Get-Content -LiteralPath $f.FullName -Encoding UTF8
    for ($i = 0; $i -lt $lines.Count; $i++) {
        foreach ($m in [regex]::Matches($lines[$i], $pattern)) {
            $target = $m.Groups[1].Value.Trim()
            if ($target -match $skip) { continue }
            $linkCount++

            # 去掉锚点与查询串，统一分隔符
            $clean = ($target -split '#')[0]
            $clean = ($clean -split '\?')[0]
            if ([string]::IsNullOrWhiteSpace($clean)) { continue }
            $clean = $clean -replace '/', '\'

            $full = if ([System.IO.Path]::IsPathRooted($clean)) { $clean } else { Join-Path $f.DirectoryName $clean }

            if (-not (Test-Path -LiteralPath $full)) {
                $bad++
                Write-Host ("[BAD] {0}:{1}  ->  {2}" -f $f.Name, ($i + 1), $target) -ForegroundColor Red
            }
        }
    }
}

Write-Host ""
Write-Host ("扫描页面 {0} 个，检查本地链接 {1} 条，坏链接 {2} 条。" -f $files.Count, $linkCount, $bad)
if ($bad -eq 0) {
    Write-Host "结果：PASS 无死链" -ForegroundColor Green
    exit 0
} else {
    Write-Host "结果：FAIL 请修掉上面列出的路径" -ForegroundColor Red
    exit 1
}