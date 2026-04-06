# ============================================================
# COMPARATIVA ANTES/DESPUÉS DE HARDENING
# ============================================================

param(
    [string]$BeforeFile = "C:\HardeningReport\servicios_ANTES.csv",
    [string]$AfterFile = "C:\HardeningReport\servicios_DESPUES.csv"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "COMPARATIVA DE HARDENING" -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan

# Cargar datos
$before = Import-Csv $BeforeFile
$after = Import-Csv $AfterFile

Write-Host "`n[1] SERVICIOS QUE CAMBIARON DE ESTADO:" -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Gray

$changed = @()
foreach ($svc in $before) {
    $afterSvc = $after | Where-Object { $_.Name -eq $svc.Name }
    if ($afterSvc -and $svc.Status -ne $afterSvc.Status) {
        $changed += $svc.Name
        $statusChange = "$($svc.Status) → $($afterSvc.Status)"
        if ($afterSvc.Status -eq "Stopped") { 
            Write-Host "    ✓ $($svc.Name): $statusChange" -ForegroundColor Green 
        } else {
            Write-Host "    ⚠ $($svc.Name): $statusChange" -ForegroundColor Yellow 
        }
    }
}

if ($changed.Count -eq 0) {
    Write-Host "    No se detectaron cambios en servicios" -ForegroundColor Gray
}

Write-Host "`n[2] SERVICIOS DESHABILITADOS (StartType = Disabled):" -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Gray
$disabledServices = $after | Where-Object { $_.StartType -eq "Disabled" }
foreach ($svc in $disabledServices) {
    Write-Host "    ✗ $($svc.Name) - $($svc.DisplayName)" -ForegroundColor Red
}

Write-Host "`n[3] RESUMEN DE CAMBIOS:" -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Gray
Write-Host "Total servicios ANTES: $($before.Count)" -ForegroundColor White
Write-Host "Total servicios DESPUÉS: $($after.Count)" -ForegroundColor White
Write-Host "Servicios que cambiaron estado: $($changed.Count)" -ForegroundColor $(if($changed.Count -gt 0){'Green'}else{'Gray'})
Write-Host "Servicios deshabilitados: $($disabledServices.Count)" -ForegroundColor $(if($disabledServices.Count -gt 0){'Green'}else{'Gray'})

Write-Host "`n[4] RECOMENDACIONES PENDIENTES:" -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Gray

# Verificar servicios críticos que deberían estar deshabilitados
$criticalToDisable = @("RemoteRegistry", "WinRM", "XblAuthManager")
foreach ($svc in $criticalToDisable) {
    $state = $after | Where-Object { $_.Name -eq $svc }
    if ($state -and $state.StartType -ne "Disabled") {
        Write-Host "    ⚠ $svc debería estar deshabilitado" -ForegroundColor Red
    }
}

Write-Host "`n========================================" -ForegroundColor Cyan