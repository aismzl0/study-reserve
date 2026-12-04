<#
  preflight.ps1 —— 提交前门禁（study-reserve 专用）
  用法：powershell -NoProfile -ExecutionPolicy Bypass -File scripts\preflight.ps1
  退出码：0 = 全过；1 = 有阻断问题（不许提交）
#>
param([string]$Root = '')

if (-not $Root) {
    if ($PSScriptRoot) { $Root = Split-Path -Parent $PSScriptRoot } else { $Root = (Get-Location).Path }
}
$Root = (Resolve-Path $Root).Path
Set-Location $Root

$script:fail = 0
$script:warn = 0
function Section($t) { Write-Host ""; Write-Host "== $t" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "  [ OK ] $m" -ForegroundColor Green }
function Bad($m)  { Write-Host "  [FAIL] $m" -ForegroundColor Red }
function Note($m) { Write-Host "  [WARN] $m" -ForegroundColor Yellow }

# ── 1 页面齐全 ───────────────────────────────────────────
Section "1/6 页面齐全（比赛要求 5 页）"
$pages = @('index.htm', 'ls_01.html', 'ls_02.html', 'ls_03.html', 'ls_04.html')
foreach ($pg in $pages) {
    if (Test-Path -LiteralPath $pg) { Ok $pg } else { Bad "$pg 不存在 —— 导航会 404"; $script:fail++ }
}

# ── 2 死链 ───────────────────────────────────────────────
Section "2/6 本地链接与资源"
$pattern = '(?:href|src)\s*=\s*["'']([^"'']*)["'']'
$skip    = '^(https?:|mailto:|tel:|javascript:|data:|#$|$)'
$cnt = 0; $bad = 0
foreach ($f in (Get-ChildItem -File | Where-Object { $_.Extension -in '.htm', '.html' })) {
    $lines = Get-Content -LiteralPath $f.FullName -Encoding UTF8
    for ($i = 0; $i -lt $lines.Count; $i++) {
        foreach ($m in [regex]::Matches($lines[$i], $pattern)) {
            $t = $m.Groups[1].Value.Trim()
            if ($t -match $skip) { continue }
            $cnt++
            $c = ($t -split '#')[0]; $c = ($c -split '\?')[0]
            if ([string]::IsNullOrWhiteSpace($c)) { continue }
            $c = $c -replace '/', '\'
            $full = if ([System.IO.Path]::IsPathRooted($c)) { $c } else { Join-Path $f.DirectoryName $c }
            if (-not (Test-Path -LiteralPath $full)) {
                $bad++
                Write-Host ("  [FAIL] {0}:{1} -> {2}" -f $f.Name, ($i + 1), $t) -ForegroundColor Red
            }
        }
    }
}
if ($bad -eq 0) { Ok "本地链接 $cnt 条全部存在" } else { $script:fail += $bad }

# ── 3 样式契约 ───────────────────────────────────────────
Section "3/6 样式契约（页面 class 必须在 style.css 有定义）"
$cssPath = 'css\style.css'
if (-not (Test-Path $cssPath)) {
    Bad "缺 $cssPath"; $script:fail++
} else {
    $css = Get-Content -LiteralPath $cssPath -Raw -Encoding UTF8
    $defined = @{}
    foreach ($m in [regex]::Matches($css, '\.([A-Za-z][\w-]*)')) { $defined[$m.Groups[1].Value] = 1 }
    $missingTotal = 0
    foreach ($f in (Get-ChildItem -File | Where-Object { $_.Extension -in '.htm', '.html' })) {
        $html = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
        $used = @{}
        foreach ($m in [regex]::Matches($html, 'class\s*=\s*"([^"]*)"')) {
            foreach ($c in ($m.Groups[1].Value -split '\s+')) { if ($c) { $used[$c] = 1 } }
        }
        $missing = @($used.Keys | Where-Object { -not $defined.ContainsKey($_) -and -not $_.StartsWith('js-') } | Sort-Object)
        if ($missing.Count -gt 0) {
            $missingTotal += $missing.Count
            Write-Host ("  [FAIL] {0} 用了未定义的 class: {1}" -f $f.Name, ($missing -join ', ')) -ForegroundColor Red
        }
    }
    if ($missingTotal -eq 0) { Ok "全部页面 class 都有定义（已定义 $($defined.Count) 个）" } else { $script:fail += $missingTotal }
}

# ── 4 CSS 结构 ───────────────────────────────────────────
Section "4/6 CSS 结构"
if (Test-Path $cssPath) {
    $raw  = Get-Content -LiteralPath $cssPath -Raw -Encoding UTF8
    $code = [regex]::Replace($raw, '/\*.*?\*/', '')
    if ($code.Contains([char]0xFFFD)) { Bad "存在 U+FFFD 替换字符：编码被破坏过（另存为 UTF-8 无 BOM）"; $script:fail++ }
    if ($code.Split('{').Count -ne $code.Split('}').Count) { Bad "花括号不平衡"; $script:fail++ } else { Ok "花括号平衡" }
    if ($code.Split('(').Count -ne $code.Split(')').Count) { Note "小括号数量不一致（检查 url()/calc()）"; $script:warn++ }
    $suspect = @()
    foreach ($m in [regex]::Matches($code, '\{([^{}]*)\}')) {
        foreach ($d in ($m.Groups[1].Value -split ';')) {
            $s = $d.Trim()
            if ($s -and -not $s.Contains(':')) { $suspect += $s.Substring(0, [Math]::Min(40, $s.Length)) }
        }
    }
    if ($suspect.Count -gt 0) { Note ("可疑声明（缺冒号）: " + (($suspect | Select-Object -First 3) -join ' | ')); $script:warn++ } else { Ok "无缺冒号声明" }
    Write-Host ("  [INFO] style.css {0} 行，@media {1} 段" -f (($raw -split "`n").Count), ([regex]::Matches($code, '@media')).Count)
}

# ── 5 必备标签 ───────────────────────────────────────────
Section "5/6 页面必备标签"
$need = @{
    'index.htm'  = @('<h1', '<title')
    'ls_01.html' = @('<table', '<title')
    'ls_02.html' = @('<form', '<title')
    'ls_03.html' = @('<title')
    'ls_04.html' = @('<title')
}
foreach ($k in $need.Keys) {
    if (-not (Test-Path $k)) { continue }
    $h = Get-Content -LiteralPath $k -Raw -Encoding UTF8
    $lack = @($need[$k] | Where-Object { -not $h.Contains($_) })
    if ($lack.Count -gt 0) { Bad ("$k 缺: " + ($lack -join ', ')); $script:fail++ } else { Ok "$k 标签齐" }
}

# ── 6 编码与卫生 ─────────────────────────────────────────
Section "6/6 编码与工作区卫生"
$strict = New-Object System.Text.UTF8Encoding($false, $true)
foreach ($f in (Get-ChildItem -Recurse -File | Where-Object { $_.Extension -in '.htm', '.html', '.css', '.md', '.ps1' -and $_.FullName -notmatch '\\\.git\\' })) {
    try { $null = $strict.GetString([System.IO.File]::ReadAllBytes($f.FullName)) }
    catch { Note "$($f.Name) 不是合法 UTF-8：中文会乱码"; $script:warn++ }
}
if (Test-Path '.git') {
    $dirty = (git status --porcelain)
    if ($dirty) { Note ("有 $(@($dirty).Count) 个未提交改动（提交前记得分组）"); $script:warn++ } else { Ok "工作区干净" }
    $branch = (git rev-parse --abbrev-ref HEAD)
    Write-Host ("  [INFO] 当前分支: {0}" -f $branch)
}

# ── 汇总 ─────────────────────────────────────────────────
Write-Host ""
if ($script:fail -eq 0) {
    Write-Host ("结果：PASS（警告 {0} 条）—— 可以提交" -f $script:warn) -ForegroundColor Green
    exit 0
} else {
    Write-Host ("结果：FAIL（阻断 {0} 项，警告 {1} 条）—— 修完再提交" -f $script:fail, $script:warn) -ForegroundColor Red
    exit 1
}
