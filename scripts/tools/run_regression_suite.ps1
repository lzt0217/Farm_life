param(
	[string]$GodotCommand = "godot",
	[switch]$SkipScreenshots
)

# 一键回归入口：编码、季节内容、地图节奏、经济、UI、项目加载和截图统一在这里检查。
$ErrorActionPreference = "Continue"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Resolve-Path (Join-Path $ScriptDir "..\..")
$Results = @()

function Invoke-RegressionStep {
	param(
		[string]$Name,
		[string[]]$Arguments
	)

	Write-Host ""
	Write-Host "== $Name ==" -ForegroundColor Cyan
	Push-Location $ProjectRoot
	try {
		& $GodotCommand @Arguments
		$exitCode = $LASTEXITCODE
	}
	finally {
		Pop-Location
	}

	$script:Results += [PSCustomObject]@{
		Name = $Name
		ExitCode = $exitCode
		Passed = ($exitCode -eq 0)
	}

	if ($exitCode -eq 0) {
		Write-Host "PASS: $Name" -ForegroundColor Green
	}
	else {
		Write-Host "FAIL: $Name (exit $exitCode)" -ForegroundColor Red
	}
}

Invoke-RegressionStep "Data regression" @("--headless", "--path", ".", "-s", "res://scripts/tools/data_regression_test.gd")
Invoke-RegressionStep "Text encoding audit" @("--headless", "--path", ".", "-s", "res://scripts/tools/text_encoding_audit.gd")
Invoke-RegressionStep "UI smoke test" @("--headless", "--path", ".", "-s", "res://scripts/tools/ui_smoke_test.gd")
Invoke-RegressionStep "Seasonal content" @("--headless", "--path", ".", "-s", "res://scripts/tools/seasonal_content_benchmark.gd")
Invoke-RegressionStep "Festival minigame balance" @("--headless", "--path", ".", "-s", "res://scripts/tools/festival_minigame_balance_benchmark.gd")
Invoke-RegressionStep "Outdoor route pacing" @("--headless", "--path", ".", "-s", "res://scripts/tools/outdoor_exploration_pacing.gd")
Invoke-RegressionStep "Outdoor NPC schedule" @("--headless", "--path", ".", "-s", "res://scripts/tools/outdoor_npc_schedule_benchmark.gd")
Invoke-RegressionStep "Outdoor daily value" @("--headless", "--path", ".", "-s", "res://scripts/tools/outdoor_daily_value_benchmark.gd")
Invoke-RegressionStep "Fishing economy" @("--headless", "--path", ".", "-s", "res://scripts/tools/fishing_economy_benchmark.gd")
Invoke-RegressionStep "Fishing playtest analysis" @("--headless", "--path", ".", "-s", "res://scripts/tools/fishing_playtest_analysis.gd")
Invoke-RegressionStep "Crab pot economy benchmark" @("--headless", "--path", ".", "-s", "res://scripts/tools/crab_pot_economy_benchmark.gd")
Invoke-RegressionStep "Artisan economy benchmark" @("--headless", "--path", ".", "-s", "res://scripts/tools/artisan_economy_benchmark.gd")
Invoke-RegressionStep "Community phase two balance" @("--headless", "--path", ".", "-s", "res://scripts/tools/community_phase_two_balance.gd")
Invoke-RegressionStep "Project load" @("--headless", "--path", ".", "--quit")
Invoke-RegressionStep "Farm scene load" @("--headless", "--path", ".", "res://scenes/world/farm_scene.tscn", "--quit-after", "1")

if (-not $SkipScreenshots) {
	Invoke-RegressionStep "UI visual screenshots" @("--path", ".", "-s", "res://scripts/tools/ui_visual_regression.gd")
}

Write-Host ""
Write-Host "Regression Summary" -ForegroundColor Cyan
foreach ($result in $Results) {
	$status = if ($result.Passed) { "PASS" } else { "FAIL" }
	$color = if ($result.Passed) { "Green" } else { "Red" }
	Write-Host ("{0,-22} {1} (exit {2})" -f $result.Name, $status, $result.ExitCode) -ForegroundColor $color
}

$failedCount = @($Results | Where-Object { $_.ExitCode -ne 0 }).Count
if ($failedCount -gt 0) {
	Write-Host ""
	Write-Host "$failedCount regression step(s) failed." -ForegroundColor Red
	exit 1
}

Write-Host ""
Write-Host "All regression steps passed." -ForegroundColor Green
exit 0
