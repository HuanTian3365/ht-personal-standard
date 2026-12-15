# 索引一致性检查
#
# 判据：每个域的 _index.md 里登记的文件数，应当等于该域直属的「应登记文件」数。
#   - 只看直属文件，不递归子目录（子目录有自己的 _index）
#   - 排除 _index.md / _流程规范.md / README.md / 00-总览.md / 下划线开头的文件
#   - 99-归档 用 README.md 当索引
#
# 用法：
#   pwsh tools/check-index.ps1 -Root .
#
# 输出每个域的 INDEX=<n> FILES=<n>，以及结论行 INDEX_OK=true|false。

param(
    [string]$Root = '.',
    [switch]$Verbose
)

$ErrorActionPreference = 'Stop'
$rootPath = (Resolve-Path -LiteralPath $Root).Path
$docsDir = Join-Path $rootPath 'docs'

if (-not (Test-Path -LiteralPath $docsDir)) {
    "INDEX_OK=false"
    "docs/ 不存在：$docsDir"
    exit 1
}

$domains = Get-ChildItem -LiteralPath $docsDir -Directory |
    Where-Object { $_.Name -match '^\d\d-' }

$excludedNames = @('_index.md', '_流程规范.md', 'README.md', '00-总览.md')

function Test-Excluded {
    param([string]$name)
    if ($excludedNames -contains $name) { return $true }
    if ($name -match '^_') { return $true }
    return $false
}

$ok = $true
foreach ($d in $domains) {
    $indexPath = Join-Path $d.FullName '_index.md'
    if (-not (Test-Path -LiteralPath $indexPath) -and (Test-Path -LiteralPath (Join-Path $d.FullName 'README.md'))) {
        $indexPath = Join-Path $d.FullName 'README.md'
    }
    if (-not (Test-Path -LiteralPath $indexPath)) {
        "DOMAIN=$($d.Name) INDEX=0 FILES=? NO_INDEX"
        $ok = $false
        continue
    }

    $indexText = [IO.File]::ReadAllText($indexPath)

    # 索引里指向本域直属文件的链接（去重，排除被排除项）
    $linked = New-Object System.Collections.Generic.HashSet[string]
    $indexBase = $d.FullName
    foreach ($m in [regex]::Matches($indexText, '\]\(([^)\s]+)\)')) {
        $url = ($m.Groups[1].Value -split '#')[0]
        if ($url -match '^(https?:|mailto:|tel:)') { continue }
        if ($url -match '[\{\}<>*…]|XXX|NN-') { continue }
        $full = [IO.Path]::GetFullPath((Join-Path $indexBase $url))
        $parent = [IO.Path]::GetDirectoryName($full)
        if ($parent -ne $d.FullName) { continue }   # 只算直属
        if (Test-Excluded ([IO.Path]::GetFileName($full))) { continue }
        [void]$linked.Add($full)
    }

    $registryFiles = Get-ChildItem -LiteralPath $d.FullName -File -Filter *.md |
        Where-Object { -not (Test-Excluded $_.Name) }

    $actual = @($registryFiles)
    $indexCount = $linked.Count
    $fileCount = $actual.Count

    $flag = if ($indexCount -eq $fileCount) { 'OK' } else { 'MISMATCH'; $ok = $false }

    "DOMAIN=$($d.Name) INDEX=$indexCount FILES=$fileCount $flag"

    if ($Verbose -and $indexCount -ne $fileCount) {
        $linkedNames = $linked | ForEach-Object { [IO.Path]::GetFileName($_) }
        "  已登记: $($linkedNames -join ', ')"
        "  实际有: $($actual | ForEach-Object { $_.Name } | Join-String -Separator ', ')"
    }
}

"INDEX_OK=$($ok.ToString().ToLower())"
if (-not $ok) { exit 1 }
exit 0
