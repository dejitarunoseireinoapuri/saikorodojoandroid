$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot 'capture.ps1'
function Get-Texts {
    [xml]$ui = Get-Content -Raw (Join-Path $PSScriptRoot 'search-current.xml')
    return @($ui.SelectNodes('//node[string-length(@text)>0]') | ForEach-Object { $_.text })
}
& $helper -Action Inspect -Name search-current | Out-Null
for ($attempt=0; $attempt -lt 8; $attempt++) {
    $texts = Get-Texts
    if ($texts -contains 'Superior o inferior') { Write-Output 'Found Superior o inferior; waiting for capture.'; exit 0 }
    if ($texts -notcontains 'Empezar') { throw 'Expected minigame introduction.' }
    $game = @('Par o impar','Secuencia','Blackjack') | Where-Object { $texts -contains $_ }
    if (@($game).Count -ne 1) { throw 'Unknown minigame.' }
    Write-Output "Finishing repeated minigame: $game"
    & $helper -Action TextTap -Label 'Empezar' -Name search-current | Out-Null
    for ($round=0; $round -lt 10; $round++) {
        $texts = Get-Texts
        if ($texts -contains 'Nivel 16') { break }
        if ($texts -notcontains $game) { throw 'Unexpected game screen.' }
        if ($texts -contains 'Continuar') {
            & $helper -Action TextTap -Label 'Continuar' -Name search-current | Out-Null
        } elseif ($game -eq 'Par o impar' -and $texts -contains 'Par') {
            & $helper -Action TextTap -Label 'Par' -Name search-current | Out-Null
        } elseif ($game -eq 'Secuencia' -and $texts -contains 'Descartar') {
            & $helper -Action TextTap -Label 'Descartar' -Name search-current | Out-Null
        } elseif ($game -eq 'Blackjack' -and $texts -contains 'Plantarse') {
            & $helper -Action TextTap -Label 'Plantarse' -Name search-current | Out-Null
        } else {
            Start-Sleep -Milliseconds 2500
            & $helper -Action Inspect -Name search-current | Out-Null
        }
    }
    $texts = Get-Texts
    if ($texts -notcontains 'Nivel 16') { throw 'Not back at level 16; stopping.' }
    & $helper -Action Tap -X 1100 -Y 165 -Name search-current | Out-Null
}
throw 'Attempt limit reached; inspect the current screen.'
