# Local build only. Does not publish GitHub Pages or change the analyst runtime.
param([switch]$CodeMap)

$taskR = Join-Path (Get-ItemProperty 'HKCU:\SOFTWARE\R-core\R').InstallPath 'bin\Rscript.exe'
$taskPandoc = Join-Path $env:LOCALAPPDATA 'Programs\Positron\resources\app\quarto\bin\tools\pandoc.exe'
$taskOldPandoc = $env:RSTUDIO_PANDOC
$taskQuarto = Join-Path $env:LOCALAPPDATA 'Programs\Positron\resources\app\quarto\bin\quarto.exe'
$taskOldQuarto = $env:REPRODUCIBLEAI_QUARTO
Push-Location (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
try {
  if (!(Test-Path -LiteralPath $taskPandoc)) { throw 'Configured Pandoc was not found.' }
  if (!(Test-Path -LiteralPath $taskQuarto)) { throw 'Configured Quarto was not found.' }
  $env:RSTUDIO_PANDOC = Split-Path -Parent $taskPandoc
  $env:REPRODUCIBLEAI_QUARTO = $taskQuarto
  $taskArgs = @('--vanilla', 'dev/scripts/build-docs.R')
  if ($CodeMap) { $taskArgs += '--code-map' }
  & $taskR @taskArgs
  if ($LASTEXITCODE -ne 0) { throw 'Documentation build failed.' }
} finally {
  $env:RSTUDIO_PANDOC = $taskOldPandoc
  $env:REPRODUCIBLEAI_QUARTO = $taskOldQuarto
  Pop-Location
}
