# 双口径链接检查
#
# 口径 A：markdown 链接 ](path) 指向的仓库内路径是否存在。
# 口径 B：反引号里的仓库内路径是否存在（原体系只查 A，纯文字路径全漏）。
#
# 口径 B 的解析规则：
#   - 只查「文档路径」：以 docs/ 或 01-..09- / 99- 开头
#   - 先按文件所在目录解析，不存在再按 docs/ 根解析，任一命中即算通过
#   - 含 {{ }} / NN / XXX / … / < > 的形态示意路径跳过
#   - 文件里写了 <!-- link-check: off --> 则整份跳过（示例文档用）
#
# 用法：
#   pwsh tools/check-links.ps1 -Root .
#
# 输出两行 A_BROKEN=<n> / B_BROKEN=<n>。两个都是 0 才算绿。

param(
    [string]$Root = '.',
    [switch]$Verbose
)

$ErrorActionPreference = 'Stop'
$rootPath = (Resolve-Path -LiteralPath $Root).Path
$docsRoot = Join-Path $rootPath 'docs'

$skipDirPattern = '\\(node_modules|\.git|dist|build|out|97-|98-|暂存)(\\|$)'

function Get-DocFiles {
    $files = @()
    $agents = Join-Path $rootPath 'AGENTS.md'
    if (Test-Path -LiteralPath $agents) { $files += (Get-Item -LiteralPath $agents) }
    if (Test-Path -LiteralPath $docsRoot) {
        $files += Get-ChildItem -LiteralPath $docsRoot -Recurse -File -Filter *.md |
            Where-Object { $_.FullName -notmatch $skipDirPattern }
    }
    return $files
}

function Test-Rel {
    param([string]$BaseDir, [string]$Rel)
    if ([string]::IsNullOrWhiteSpace($Rel)) { return $false }
    try { return (Test-Path -LiteralPath (Join-Path $BaseDir $Rel)) } catch { return $false }
}

$brokenA = New-Object System.Collections.Generic.List[string]
$brokenB = New-Object System.Collections.Generic.List[string]

foreach ($file in Get-DocFiles) {
    $text = [IO.File]::ReadAllText($file.FullName)
    if ($text -match '<!--\s*link-check:\s*off') { continue }

    $baseDir = if ($file.Name -eq 'AGENTS.md' -and $file.DirectoryName -eq $rootPath) { $rootPath } else { $file.DirectoryName }

    # ---- 口径 A ----
    foreach ($m in [regex]::Matches($text, '\]\(\s*([^)\s]+)\s*\)')) {
        $url = $m.Groups[1].Value
        if ($url -match '^(https?:|mailto:|tel:|#|data:)') { continue }
        $pathOnly = ($url -split '#')[0]
        if ([string]::IsNullOrWhiteSpace($pathOnly)) { continue }
        if ($pathOnly -match '[\{\}<>*…]|XXX|NN-') { continue }
        $bases = @($baseDir)
        if ($docsRoot -and $baseDir -ne $docsRoot) { $bases += $docsRoot }
        $hit = $false
        foreach ($b in $bases) { if (Test-Rel -BaseDir $b -Rel $pathOnly) { $hit = $true; break } }
        if (-not $hit) { $brokenA.Add("$($file.FullName) -> $pathOnly") }
    }

    # ---- 口径 B ----
    foreach ($m in [regex]::Matches($text, '`([^`\r\n]+)`')) {
        $raw = $m.Groups[1].Value.Trim()
        if ($raw -notmatch '\.md$') { continue }
        if ($raw -match '[\s<>*|{}\[\]…]') { continue }
        if ($raw -match '^(https?:|mailto:|tel:|#)') { continue }
        if ($raw -match '^[A-Za-z]:') { continue }
        if ($raw -match '(^|/)暂存(/|$)') { continue }
        if ($raw -match 'NN|XXX|-开发中-|-已完成-|-未实现-|-待测试-|-发起-|-废弃-') { continue }
        # 只查文档路径
        if ($raw -notmatch '^(docs/|0[1-9]-|99-)') { continue }
        $cands = @()
        if ($raw -match '^docs/') {
            # 带 docs/ 前缀：剥掉后按 docs 根解析，也允许从项目根解析
            $cands += ,@($docsRoot, $raw.Substring(5))
            $cands += ,@($rootPath, $raw)
        } else {
            $cands += ,@($baseDir, $raw)
            if ($docsRoot -and $baseDir -ne $docsRoot) { $cands += ,@($docsRoot, $raw) }
        }
        $hit = $false
        foreach ($c in $cands) { if (Test-Rel -BaseDir $c[0] -Rel $c[1]) { $hit = $true; break } }
        if (-not $hit) { $brokenB.Add("$($file.FullName) -> $raw") }
    }
}

"A_BROKEN=$($brokenA.Count)"
"B_BROKEN=$($brokenB.Count)"

if ($Verbose) {
    if ($brokenA.Count -gt 0) { "`n--- 口径 A 明细 ---"; $brokenA | ForEach-Object { "A $_" } }
    if ($brokenB.Count -gt 0) { "`n--- 口径 B 明细 ---"; $brokenB | ForEach-Object { "B $_" } }
}

if ($brokenA.Count -gt 0 -or $brokenB.Count -gt 0) { exit 1 }
exit 0
