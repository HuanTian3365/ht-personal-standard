# 五项自检（装完必跑，改完体系必跑）
#
# 1. 链接：双口径都为 0
# 2. 索引：每域 _index 行数 = 实际文件数
# 3. 状态：文件名/目录名里的状态词都在状态机表里
# 4. 看板：在办的活儿都能在目录里找到对应文件
# 5. 槽位：没有残留 {{...}}（未填的槽位）
#
# 用法：
#   pwsh tools/selfcheck.ps1 -Root .
#
# 输出 SELFCHECK_OK=true|false，以及五项各自的结论。

param(
    [string]$Root = '.'
)

$ErrorActionPreference = 'Stop'
$rootPath = (Resolve-Path -LiteralPath $Root).Path
$docsDir = Join-Path $rootPath 'docs'
$toolsDir = Join-Path $rootPath 'tools'

$fail = 0
$lines = New-Object System.Collections.Generic.List[string]

# ---------- 1. 链接 ----------
try {
    $out = & (Join-Path $toolsDir 'check-links.ps1') -Root $rootPath
    $a = 0; $b = 0
    foreach ($line in $out) {
        if ($line -match '^A_BROKEN=(\d+)') { $a = [int]$Matches[1] }
        if ($line -match '^B_BROKEN=(\d+)') { $b = [int]$Matches[1] }
    }
    if ($a -eq 0 -and $b -eq 0) {
        $lines.Add("LINK: OK A=0 B=0")
    } else {
        $fail++; $lines.Add("LINK: FAIL A=$a B=$b")
    }
} catch {
    $fail++; $lines.Add("LINK: FAIL " + $_.Exception.Message)
}

# ---------- 2. 索引 ----------
try {
    $out = & (Join-Path $toolsDir 'check-index.ps1') -Root $rootPath
    $bad = @($out | Where-Object { $_ -match 'MISMATCH|NO_INDEX' })
    if ($bad.Count -eq 0) {
        $lines.Add("INDEX: OK all domains matched")
    } else {
        $fail++; $lines.Add("INDEX: FAIL " + ($bad -join ' | '))
    }
} catch {
    $fail++; $lines.Add("INDEX: FAIL " + $_.Exception.Message)
}

# ---------- 3. 状态词 ----------
try {
    $valid = @('讨论中','已拍板','发起','未实现','开发中','待测试','已完成','废弃','完成','已转计划')
    $bad = New-Object System.Collections.Generic.List[string]
    $domainNames = @('01-上下文','02-规范','03-计划','04-待办','05-状态','06-测试','07-文档规则','08-调研','09-讨论','99-归档','05-表格')
    Get-ChildItem -LiteralPath $docsDir -Recurse -Force -Directory |
        ForEach-Object {
            $name = $_.Name
            if ($domainNames -contains $name) { return }        # 域目录本身不是"活儿"，不判状态
            if ($_.Parent.Name -eq '99-归档') { return }        # 归档的四个分栏（01-计划…04-废弃）不是状态载体
            if ($name -notmatch '^\d\d-') { return }            # 没有编号前缀的不是状态载体
            $tmp = $name -replace '^\d\d-', ''
            $first = ($tmp -split '-')[0]
            if ($valid -notcontains $first) {
                $bad.Add($_.FullName.Replace($docsDir, '.'))
            }
        }
    if ($bad.Count -eq 0) {
        $lines.Add("STATE: OK all state words valid")
    } else {
        $fail++; $lines.Add("STATE: FAIL " + ($bad -join ', '))
    }
} catch {
    $fail++; $lines.Add("STATE: FAIL " + $_.Exception.Message)
}

# ---------- 4. 看板 ----------
try {
    $board = Join-Path $docsDir '05-状态\01-当前进度.md'
    if (-not (Test-Path -LiteralPath $board)) {
        $fail++; $lines.Add("BOARD: FAIL 看板不存在")
    } else {
        $text = [IO.File]::ReadAllText($board)
        $m = [regex]::Match($text, '(?s)## 二、在办的活儿(.*?)(\r?\n## |\z)')
        $section = $m.Groups[1].Value
        $rows = @($section -split "`n" | Where-Object {
            $_ -match '^\|' -and $_ -notmatch '^\|\s*-+' -and $_ -notmatch '活儿\s*\|' -and $_ -notmatch '（暂无）'
        })
        $missing = New-Object System.Collections.Generic.List[string]
        foreach ($row in $rows) {
            $cells = ($row -split '\|') | ForEach-Object { $_.Trim() }
            if ($cells.Count -lt 2) { continue }
            $name = $cells[1]
            # 去掉 markdown 链接语法，只留标题文字
            $name = [regex]::Replace($name, '\[([^\]]*)\]\([^)]*\)', '$1').Trim()
            if ([string]::IsNullOrWhiteSpace($name)) { continue }
            # 先找目录（计划），再找文件（待办）
            $found = Get-ChildItem -LiteralPath $docsDir -Recurse -Directory |
                Where-Object { $_.Name -like "*$name*" } | Select-Object -First 1
            if (-not $found) {
                $found = Get-ChildItem -LiteralPath $docsDir -Recurse -File -Filter *.md |
                    Where-Object { $_.BaseName -like "*$name*" -and $_.Name -ne '01-当前进度.md' } |
                    Select-Object -First 1
            }
            if (-not $found) { $missing.Add($name) }
        }
        if ($missing.Count -eq 0) {
            $lines.Add("BOARD: OK 在办 " + $rows.Count + " 行均可定位")
        } else {
            $fail++; $lines.Add("BOARD: FAIL 找不到 " + ($missing -join ', '))
        }
    }
} catch {
    $fail++; $lines.Add("BOARD: FAIL " + $_.Exception.Message)
}

# ---------- 5. 槽位残留 ----------
try {
    $hits = New-Object System.Collections.Generic.List[string]
    Get-ChildItem -LiteralPath $docsDir -Recurse -File -Filter *.md | ForEach-Object {
        $t = [IO.File]::ReadAllText($_.FullName)
        $mm = [regex]::Matches($t, '\{\{[A-Z0-9_]+\}\}')
        if ($mm.Count -gt 0) { $hits.Add($_.Name + "(" + $mm.Count + ")") }
    }
    if ($hits.Count -eq 0) {
        $lines.Add("SLOT: OK 无槽位残留")
    } else {
        $fail++; $lines.Add("SLOT: FAIL " + ($hits -join '; '))
    }
} catch {
    $fail++; $lines.Add("SLOT: FAIL " + $_.Exception.Message)
}

$lines | ForEach-Object { $_ }
""
if ($fail -eq 0) { "SELFCHECK_OK=true"; exit 0 }
""
"SELFCHECK_OK=false ($fail 项未过)"
exit 1
