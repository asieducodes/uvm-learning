<#
  run.ps1 - compile and run a UVM testbench with Questa (UVM 1.2)

  Run it from inside an exercise or project folder that has a files.f filelist:
    ..\scripts\run.ps1                       # batch run, top module "tb"
    ..\scripts\run.ps1 -Test alu_rand_test   # pick a UVM test
    ..\scripts\run.ps1 -Seed 12345           # rerun an exact seed
    ..\scripts\run.ps1 -Verbosity UVM_HIGH   # more messages
    ..\scripts\run.ps1 -Gui                  # open the GUI with waveforms
    ..\scripts\run.ps1 -Top tb_top           # different top module name
#>
param(
  [string]$Top       = "tb",
  [string]$Test      = "",
  [string]$Seed      = "random",
  [string]$Verbosity = "UVM_MEDIUM",
  [switch]$Gui
)

$UvmHome = "C:/questasim64_2024.1/uvm-1.2"

if (-not (Test-Path files.f)) { Write-Host "No files.f in this folder" -ForegroundColor Red; exit 1 }

# 1. Fresh library, pointed at UVM 1.2
if (Test-Path work) { vdel -all | Out-Null }
vlib work | Out-Null
vmap mtiUvm $UvmHome | Out-Null

# 2. Compile everything listed in files.f
vlog -sv -L mtiUvm -f files.f
if ($LASTEXITCODE -ne 0) { Write-Host "`nCOMPILE FAILED" -ForegroundColor Red; exit 1 }

# 3. Simulate
$simArgs = @("-L", "mtiUvm", "work.$Top", "-sv_seed", $Seed, "+UVM_VERBOSITY=$Verbosity")
if ($Test) { $simArgs += "+UVM_TESTNAME=$Test" }

if ($Gui) {
  vsim -voptargs=+acc -classdebug -uvmcontrol=all @simArgs -do "add wave -r /*; run -all"
  exit 0
}

vsim -c @simArgs -l sim.log -do "run -all; quit -f"

# 4. Pass/fail verdict from the log
$log = Get-Content sim.log -Raw
$pass = ($log -match "UVM_ERROR :\s+0") -and ($log -match "UVM_FATAL :\s+0") -and ($log -match "Errors: 0,")
if ($pass) { Write-Host "`nTEST PASSED" -ForegroundColor Green; exit 0 }
else       { Write-Host "`nTEST FAILED  (see sim.log)" -ForegroundColor Red; exit 1 }
