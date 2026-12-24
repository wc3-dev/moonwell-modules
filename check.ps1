# Sees to what each module promises: its size, its page, and that the test map plays all it offers.
# The code in the pages is checked by the tool of the core, which is looked for beside this folder.
param([string]$Mw = "$PSScriptRoot\..\moonwell-core\tool\bin\Release\net10.0\mw.exe")
$Most = 200 # lines of code
$Wide = 100 # letters in a line
$wrong = @()
$test = (Get-ChildItem "$PSScriptRoot\test", "$PSScriptRoot\testsave" -Recurse -Filter *.luau |
  Where-Object { $_.FullName -notmatch '[\\/]build[\\/]' } | # it holds the code of the pages
  ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"

foreach ($file in Get-ChildItem $PSScriptRoot -Recurse -Include *.luau, *.md, *.ps1) {
  $at = 0
  foreach ($line in Get-Content $file.FullName) {
    $at++
    if ($line.Length -gt $Wide) { $wrong += "$($file.FullName):${at}: $($line.Length) letters" }
  }
}

foreach ($file in Get-Item "$PSScriptRoot\*\init.luau") {
  $module, $lines = $file.Directory.Name, (Get-Content $file.FullName)
  $code = @($lines | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*--' }).Count
  if ($code -gt $Most) { $wrong += "${module}: $code lines of code, and $Most are the most" }
  $page = "$($file.DirectoryName)\manual.md"
  $page = if (Test-Path $page) { Get-Content $page -Raw } else { '' }
  $names = $lines | Select-String '^(?:function ([A-Z]\w+\.\w+)\(|([A-Z]\w+\.\w+) = )' |
    ForEach-Object { -join $_.Matches[0].Groups[1, 2].Value }
  foreach ($name in $names) {
    $whole = '\b' + [regex]::Escape($name) + '\b'
    if ($page -cnotmatch $whole) { $wrong += "${module}: $name is not in its manual" }
    if ($test -cnotmatch $whole) { $wrong += "${module}: no scene plays $name" }
  }
  "{0,-8} {1,3} lines, {2,2} names" -f $module, $code, @($names).Count
}

# Each piece of code in a page becomes a function in a map of its own, which the tool builds.
$map = "$PSScriptRoot\test\build\pages"
if (Test-Path $map) { Remove-Item -Recurse -Force $map }
New-Item -ItemType Directory "$map\code" | Out-Null
'{ "name": "Pages", "core": "../../../../moonwell-core/core", "map": "../../map.w3x",
  "modules": "../../.." }' | Set-Content "$map\mw.json"
'print("pages")' | Set-Content "$map\code\main.luau"
foreach ($page in Get-Item "$PSScriptRoot\*\manual.md", "$PSScriptRoot\README.md") {
  $count = 0
  foreach ($piece in [regex]::Matches((Get-Content $page -Raw), '(?s)```lua\r?\n(.*?)```')) {
    $count++
    "return function(hero: unit)`n$($piece.Groups[1].Value)end" |
      Set-Content "$map\code\$($page.Directory.Name)$count.luau"
  }
}

Push-Location $map
if (Get-Command $Mw -ErrorAction SilentlyContinue) {
  $told = & $Mw build 2>&1 | ForEach-Object { "$_" }
  if ($LASTEXITCODE -ne 0) { $wrong += $told }
} else { $wrong += "there is no tool at $Mw" }
Pop-Location

$wrong
exit [int]($wrong.Count -gt 0)
