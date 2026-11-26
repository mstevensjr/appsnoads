<#
  check-links.ps1 - the site's store-link check (Sudoku round 106, notes 141).
  Run:  powershell -NoProfile -File tools\check-links.ps1      (exit 0 = pass, 1 = fail)

  Every apps.apple.com / play.google.com / apps.microsoft.com URL in a published page must be one of the
  known good links below; the old Simply Sudoku listings may appear only in simple-sudoku.html; a bare
  "apps.apple.com/app/id" with no number fails. HTML comments are ignored (line numbers are kept).
  Scanned: every .html and .md except README.md and CLAUDE.md (docs about the site). news-testing*/, _posts/
  and _drafts/ are scanned too: _config.yml does not exclude news-testing*/ (they are published, noindex),
  and a draft that goes live should already be right.
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

# Known good links: the two Sudoku apps (current) ...
$good = @(
  'https://apps.apple.com/app/id6831887350',                        # Sudoku by ANA
  'https://apps.apple.com/app/id6831887350?action=write-review',
  'https://apps.apple.com/app/id6831886737',                        # Sudoku Pro by ANA
  'https://apps.apple.com/app/id6831886737?action=write-review',
  'https://play.google.com/store/apps/details?id=com.appsnoads.sudoku',
  'https://play.google.com/store/apps/details?id=com.appsnoads.sudoku.pro'
)
# ... and the retired Simply Sudoku (allowed only on its own "we've moved" page).
$old = @(
  'https://apps.apple.com/app/id6799698344',
  'https://play.google.com/store/apps/details?id=com.appsnoads.simplysudoku_v1'
)
$oldOnlyIn = 'simple-sudoku.html'
$oldMarkers = 'id6799698344', 'simplysudoku'   # any other Simply Sudoku (Pro) listing is caught here

$files = Get-ChildItem -Path $root -Recurse -File -Include *.html, *.md |
  Where-Object { $_.FullName -notmatch '\\(\.git|node_modules)\\' -and $_.Name -notin 'README.md', 'CLAUDE.md' }

$bad = New-Object System.Collections.Generic.List[string]
$count = 0
foreach ($f in $files) {
  $rel = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
  $text = [IO.File]::ReadAllText($f.FullName)
  # blank out comments but keep the newlines so line numbers stay true
  $text = [regex]::Replace($text, '<!--.*?-->', { param($m) ([regex]::Replace($m.Value, '[^\r\n]', ' ')) }, 'Singleline')
  $lines = $text -split "`n"
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ($line -match 'apps\.apple\.com/app/id(?!\d)') { $bad.Add("${rel}:$($i+1): apple link with no app number") }
    foreach ($m in [regex]::Matches($line, 'https?://(?:apps\.apple\.com|play\.google\.com|apps\.microsoft\.com)[^"''\s<>)]*')) {
      $url = $m.Value.TrimEnd('.', ',', ';')
      $count++
      if ($old -contains $url) {
        if ($rel -ne $oldOnlyIn) { $bad.Add("${rel}:$($i+1): old Simply Sudoku listing outside ${oldOnlyIn}: $url") }
      }
      elseif ($good -notcontains $url) {
        $why = 'not on the allowlist'
        foreach ($k in $oldMarkers) { if ($url -match $k -and $rel -ne $oldOnlyIn) { $why = 'an old Simply Sudoku listing' } }
        $bad.Add("${rel}:$($i+1): $why : $url")
      }
    }
  }
}

if ($bad.Count -gt 0) {
  $bad | ForEach-Object { Write-Host "FAIL $_" }
  Write-Host "check-links: $($bad.Count) problem(s) in $($files.Count) files"
  exit 1
}
Write-Host "check-links: OK - $count store link(s) in $($files.Count) files, all on the allowlist"
exit 0
