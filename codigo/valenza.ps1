# Valenza Store: instala (sem parametro) ou remove (-Remover). Criado por Valenza.dev
# Os arquivos do jogo nao vem no pacote: a diferenca e aplicada na copia de quem instala, e o original fica guardado.
param([string]$Vodka = '', [string]$Jogo = '', [switch]$Remover, [switch]$Forcar)
$ErrorActionPreference = 'Stop'
$Pkg = Split-Path -Parent $PSScriptRoot
$Nome = 'Valenza Store'
function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c }
function Para($m, $dica = '') { Say $m Red; if ($dica) { Say $dica Yellow }; exit 1 }
trap { Say "Algo deu errado: $($_.Exception.Message)" Red; Say 'Feche o jogo e rode de novo. Se continuar, mande esta mensagem para o autor.' Yellow; exit 1 }
function Tem($p) { Test-Path -LiteralPath $p }
function Test-Vodka($p) { $p -and (Tem (Join-Path $p 'vodka.exe')) }
function Test-Jogo($p) { $p -and (Tem (Join-Path $p 'levels.rpf')) -and (Tem (Join-Path $p 'packs.rpf')) }
function Escolhe($texto, $teste, $sub, $erro) {
	Add-Type -AssemblyName System.Windows.Forms
	Say "$texto..." Yellow
	while ($true) {
		$dlg = New-Object System.Windows.Forms.FolderBrowserDialog
		$dlg.Description = "${Nome}: $texto"; $dlg.ShowNewFolderButton = $false
		if ($dlg.ShowDialog() -ne 'OK') { Para 'Cancelado.' }
		foreach ($d in $dlg.SelectedPath, (Join-Path $dlg.SelectedPath $sub)) { if (& $teste $d) { return $d } }
		[System.Windows.Forms.MessageBox]::Show($erro, $Nome) | Out-Null
	}
}

# ---- pastas ----
$cfg = $null
$arqCfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
if (Tem $arqCfg) { try { $cfg = Get-Content -LiteralPath $arqCfg -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
if ($Vodka -and -not (Test-Vodka $Vodka)) { Para "Nao achei o vodka.exe em $Vodka" }
if (-not $Vodka) { $d = $Pkg; while ($d) { if (Test-Vodka $d) { $Vodka = $d; break }; $d = Split-Path -Parent $d } }
if (-not $Vodka) { $p = Get-Process vodka-launcher, vodka -ErrorAction SilentlyContinue | Select-Object -First 1; if ($p -and $p.Path -and (Test-Vodka (Split-Path -Parent $p.Path))) { $Vodka = Split-Path -Parent $p.Path } }
if (-not $Vodka -and $cfg -and $cfg.paths.larpExe -and (Test-Vodka (Split-Path -Parent $cfg.paths.larpExe))) { $Vodka = Split-Path -Parent $cfg.paths.larpExe }
if (-not $Vodka) { $Vodka = Escolhe 'escolha a pasta do VODKA (a que tem o vodka.exe)' ${function:Test-Vodka} 'VODKA' 'Essa pasta nao tem o vodka.exe. Escolha a pasta do VODKA.' }
$Vodka = (Resolve-Path -LiteralPath $Vodka).ProviderPath.TrimEnd('\')
if ($Jogo -and -not (Test-Jogo $Jogo)) { Para "Nao achei os arquivos do jogo em $Jogo" }
if (-not $Jogo) { foreach ($d in (Split-Path -Parent $Vodka), $Vodka, $(if ($cfg) { $cfg.paths.gameDir })) { if (Test-Jogo $d) { $Jogo = $d; break } } }
if (-not $Jogo) { $Jogo = Escolhe 'escolha a pasta do GTA VI (a que tem o levels.rpf)' ${function:Test-Jogo} 'GTA6' 'Essa pasta nao tem o levels.rpf e o packs.rpf. Escolha a pasta do jogo.' }
$Jogo = (Resolve-Path -LiteralPath $Jogo).ProviderPath.TrimEnd('\')
Say "VODKA: $Vodka" Green
Say "Jogo:  $Jogo" Green
if (Get-Process vodka, game_scarlett_master -ErrorAction SilentlyContinue) { Para 'O jogo esta aberto. Feche e rode de novo.' }

$receita = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'receita.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$dados = Join-Path $PSScriptRoot 'dados'
$copia = Join-Path $Jogo 'valenza-store-originais'
$MB4 = 4194304

# ---- ferramentas ----
function Resumo($arq) { (Get-FileHash -LiteralPath $arq -Algorithm SHA256).Hash.ToLower() }
function Resumo-Bytes($b) { $s = [Security.Cryptography.SHA256]::Create(); try { [BitConverter]::ToString($s.ComputeHash($b)).Replace('-', '').ToLower() } finally { $s.Dispose() } }
function Le-Trecho($f, $onde, $quanto) {
	$b = New-Object byte[] $quanto; $f.Position = $onde; $l = 0
	while ($l -lt $quanto) { $k = $f.Read($b, $l, $quanto - $l); if ($k -le 0) { throw 'levels.rpf menor que o esperado' }; $l += $k }
	, $b
}
function Monta($original, $a, $saida) { # original + diferenca = arquivo novo, conferido no fim
	$o = $null; $d = $null; $n = $null; $s = [Security.Cryptography.SHA256]::Create(); $buf = New-Object byte[] $MB4
	try {
		$o = [IO.File]::Open($original, 'Open', 'Read', 'Read'); $d = [IO.File]::Open((Join-Path $dados $a.dados), 'Open', 'Read', 'Read')
		$n = [IO.File]::Open($saida, 'Create', 'Write', 'None')
		foreach ($r in $a.partes) {
			$de = if ($r[0] -eq 0) { $o } else { $d }
			$de.Position = [long]$r[1]; $falta = [long]$r[2]
			while ($falta -gt 0) {
				$k = $de.Read($buf, 0, [int][Math]::Min($falta, $MB4)); if ($k -le 0) { throw "arquivo incompleto: $($a.jogo)" }
				$n.Write($buf, 0, $k); [void]$s.TransformBlock($buf, 0, $k, $null, 0); $falta -= $k
			}
		}
		[void]$s.TransformFinalBlock($buf, 0, 0); $n.Flush($true)
	} finally { foreach ($x in $o, $d, $n) { if ($x) { $x.Dispose() } } }
	if ([BitConverter]::ToString($s.Hash).Replace('-', '').ToLower() -ne $a.novo) { Remove-Item -LiteralPath $saida; throw "o arquivo montado nao confere: $($a.jogo)" }
}
function Solta($arq) { if (Tem $arq) { (Get-Item -LiteralPath $arq).IsReadOnly = $false } }
function Lista-Mod { $raiz = Join-Path $PSScriptRoot 'VODKA'; Get-ChildItem -LiteralPath $raiz -Recurse -File | ForEach-Object { $_.FullName.Substring($raiz.Length + 1) } }

$lev = $receita.interior; $levArq = Join-Path $Jogo 'levels.rpf'; $levCopia = Join-Path $copia 'interior_endzone.bin'
function Le-Interior { $f = [IO.File]::Open($levArq, 'Open', 'Read', 'Read'); try { if ($f.Length -lt [long]$lev.onde + $lev.tam) { throw 'levels.rpf menor que o esperado' }; , (Le-Trecho $f ([long]$lev.onde) ([int]$lev.tam)) } finally { $f.Dispose() } }
function Grava-Interior($b) {
	Solta $levArq; $f = [IO.File]::Open($levArq, 'Open', 'ReadWrite', 'None')
	try { $f.Position = [long]$lev.onde + $lev.ini; $f.Write($b, [int]$lev.ini, [int]$lev.muda); $f.Flush($true) } finally { $f.Dispose() }
}

# ---- situacao de cada arquivo ----
Say 'Conferindo os arquivos do jogo (pode levar um minuto)...'
$estado = @{}
foreach ($a in $receita.arquivos) {
	$g = Join-Path $Jogo $a.jogo; if (-not (Tem $g)) { Para "Falta um arquivo do jogo: $($a.jogo)" }
	$t = (Get-Item -LiteralPath $g).Length
	$h = if ($t -eq [long]$a.tamOriginal -or $t -eq [long]$a.tamNovo) { Resumo $g } else { '' }
	$estado[$a.jogo] = if ($h -eq $a.original) { 'original' } elseif ($h -eq $a.novo) { 'valenza' } else { 'outro' }
}
$atual = Le-Interior; $h = Resumo-Bytes $atual
$estado['levels.rpf'] = if ($h -eq $lev.original) { 'original' } elseif ($h -eq $lev.novo) { 'valenza' } else { 'outro' }
$outros = @($estado.Keys | Where-Object { $estado[$_] -eq 'outro' })

if ($Remover) {
	if ($outros.Count -and -not $Forcar) { Para ("Estes arquivos foram mudados depois da instalacao (outro mod ou atualizacao do jogo): " + ($outros -join ', ')) 'Remova o outro mod primeiro. Nada foi mexido.' }
	$mexer = @($receita.arquivos | Where-Object { $estado[$_.jogo] -ne 'original' })
	foreach ($a in $mexer) { # as copias precisam estar certas antes de mexer em qualquer coisa
		$c = Join-Path $copia (Split-Path $a.jogo -Leaf)
		if (-not (Tem $c) -or (Resumo $c) -ne $a.original) { Para "A copia do original nao esta em $c" 'Recupere os arquivos do jogo pela sua copia do GTA VI. Nada foi mexido.' }
	}
	if ($estado['levels.rpf'] -eq 'valenza') {
		if (-not (Tem $levCopia) -or (Resumo-Bytes ([IO.File]::ReadAllBytes($levCopia))) -ne $lev.original) { Para "A copia do interior nao esta em $levCopia" 'Nada foi mexido.' }
		Grava-Interior ([IO.File]::ReadAllBytes($levCopia))
	}
	foreach ($a in $mexer) { $g = Join-Path $Jogo $a.jogo; Solta $g; [IO.File]::Replace((Join-Path $copia (Split-Path $a.jogo -Leaf)), $g, [NullString]::Value); Say "original de volta: $($a.jogo)" }
	foreach ($m in Lista-Mod) { $p = Join-Path $Vodka $m; if (Tem $p) { Remove-Item -LiteralPath $p -Force } }
	$log = Join-Path $Vodka 'mods\valenza-store.log'; if (Tem $log) { Remove-Item -LiteralPath $log }
	foreach ($p in 'scripts\valenza_store', 'mods\stream\valenza_store') { $p = Join-Path $Vodka $p; if ((Tem $p) -and -not (Get-ChildItem -LiteralPath $p -Force)) { Remove-Item -LiteralPath $p } }
	$pre = Join-Path $Vodka 'vise_item_preload.txt' # lista de roupas que o VISE carrega ao abrir: tira so as nossas
	if (Tem $pre) {
		$l = @([IO.File]::ReadAllLines($pre)); $f = @($l | Where-Object { $receita.fichas -notcontains ($_ -replace '^KIT ', '' -split ' ')[0] })
		if ($f.Count -ne $l.Count) { [IO.File]::WriteAllLines($pre, [string[]]$f) }
	}
	if (Tem $levCopia) { Remove-Item -LiteralPath $levCopia }
	if ((Tem $copia) -and -not (Get-ChildItem -LiteralPath $copia -Force)) { Remove-Item -LiteralPath $copia }
	Say 'Valenza Store removida. Os arquivos do jogo voltaram ao original.' Cyan
	exit 0
}

# ---- instalar ----
if ($outros.Count) { Para ("Estes arquivos do jogo nao sao os originais da versao 1.0.2.1: " + ($outros -join ', ')) 'Outro mod mudou esses arquivos, ou o jogo e de outra versao. Volte os originais e rode de novo. Nada foi mexido.' }
$faltaVise = @('vise_core.dll', 'plugins\vise-luau.asi', 'plugins\vise-vfs.asi', 'plugins\vise-textures.asi', 'scripts\lib\wardrobe_shop.luau', 'scripts\lib\game_ui.luau', 'scripts\lib\prompt_helpers.luau' | Where-Object { -not (Tem (Join-Path $Vodka $_)) })
if ($faltaVise.Count) { Para ('Falta o VISE 0.9.10 (ou ele esta incompleto): ' + ($faltaVise -join ', ')) 'Baixe em https://github.com/letilav0/VISE/releases , instale e rode de novo. Nada foi mexido.' }
if ($cfg -and $cfg.launch.disableNativeMods -eq $true) { Para 'Os "Native mods" estao desligados no launcher do VODKA. Sem eles o jogo nao abre com este mod.' 'Ligue em Mods, no launcher, e rode de novo. Nada foi mexido.' }
$fazer = @($receita.arquivos | Where-Object { $estado[$_.jogo] -eq 'original' })
$precisa = 300MB; foreach ($a in $fazer) { $precisa += [long]$a.tamNovo }
$livre = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($Jogo))).AvailableFreeSpace
if ($livre -lt $precisa) { Para ('Falta espaco no disco do jogo: precisa de {0:N1} GB livres, tem {1:N1} GB.' -f ($precisa / 1GB), ($livre / 1GB)) 'Nada foi mexido.' }
New-Item -ItemType Directory -Force $copia | Out-Null
$i = 0
try {
	foreach ($a in $fazer) { $i++; Say "Preparando $i de $($fazer.Count): $($a.jogo)..."; $g = Join-Path $Jogo $a.jogo; Monta $g $a "$g.valenza" }
} catch { foreach ($a in $fazer) { $x = (Join-Path $Jogo $a.jogo) + '.valenza'; if (Tem $x) { Remove-Item -LiteralPath $x } }; throw }
foreach ($m in Lista-Mod) { # o plugin entra antes dos arquivos: sem ele o jogo recusa os novos
	$p = Join-Path $Vodka $m; New-Item -ItemType Directory -Force (Split-Path -Parent $p) | Out-Null
	Copy-Item -LiteralPath (Join-Path $PSScriptRoot "VODKA\$m") -Destination $p -Force
}
foreach ($a in $fazer) { $g = Join-Path $Jogo $a.jogo; Solta $g; [IO.File]::Replace("$g.valenza", $g, (Join-Path $copia (Split-Path $a.jogo -Leaf))) }
if ($estado['levels.rpf'] -eq 'original') {
	[IO.File]::WriteAllBytes($levCopia, $atual)
	$d = [IO.File]::ReadAllBytes((Join-Path $dados $lev.dados)); $novo = $atual.Clone(); [Array]::Copy($d, 0, $novo, [int]$lev.ini, [int]$lev.muda)
	if ((Resumo-Bytes $novo) -ne $lev.novo) { throw 'o interior montado nao confere' }
	Grava-Interior $novo
}
Say 'PRONTO! Abra o jogo e va a uma loja Endzone de Vice City.' Cyan
Say "Os arquivos originais estao guardados em $copia . Nao apague: o desinstalador usa." Yellow
exit 0
