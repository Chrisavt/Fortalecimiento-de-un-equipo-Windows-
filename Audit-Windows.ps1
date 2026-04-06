# ============================================================
# AUDITORÍA DE SEGURIDAD WINDOWS - ESTADO INICIAL/FINAL
# ============================================================

# Crear carpeta para los reportes
$ReportPath = "C:\HardeningReport"
New-Item -ItemType Directory -Force -Path $ReportPath | Out-Null

# Timestamp para los archivos
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$ReportFile = "$ReportPath\audit_$Timestamp.txt"

Write-Host "[*] Iniciando auditoría..." -ForegroundColor Cyan
Write-Host "[*] Reporte guardado en: $ReportFile" -ForegroundColor Green

# ============================================================
# 1. ESTADO DE BITLOCKER
# ============================================================
Write-Host "`n[1] Verificando BitLocker..." -ForegroundColor Yellow
$BitLocker = Get-BitLockerVolume -ErrorAction SilentlyContinue
if ($BitLocker) {
    $BitLocker | Format-List -Property MountPoint, ProtectionStatus, EncryptionMethod, KeyProtector | Out-File -FilePath $ReportFile -Append
} else {
    "BitLocker: NO ACTIVADO o no disponible" | Out-File -FilePath $ReportFile -Append
}

# ============================================================
# 2. LISTA COMPLETA DE SERVICIOS
# ============================================================
Write-Host "[2] Capturando lista de servicios..." -ForegroundColor Yellow
$ServicesFile = "$ReportPath\servicios_$Timestamp.csv"
Get-Service | Select-Object Name, DisplayName, Status, StartType | 
    Export-Csv -Path $ServicesFile -NoTypeInformation -Encoding UTF8
Write-Host "    -> Servicios exportados a: $ServicesFile" -ForegroundColor Green

# Servicios críticos a auditar específicamente
$CriticalServices = @("RemoteRegistry", "Spooler", "WinRM", "XblAuthManager", "DiagTrack", "dmwappushservice")
Write-Host "`n[2b] Servicios críticos:" -ForegroundColor Cyan
foreach ($svc in $CriticalServices) {
    $state = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if ($state) {
        Write-Host "    $svc : $($state.Status) / $($state.StartType)" -ForegroundColor $(if($state.Status -eq 'Running'){'Red'}else{'Gray'})
        "$svc : $($state.Status) / $($state.StartType)" | Out-File -FilePath $ReportFile -Append
    }
}

# ============================================================
# 3. PUERTOS ABIERTOS (antes de hardening)
# ============================================================
Write-Host "[3] Escaneando puertos abiertos (LISTENING)..." -ForegroundColor Yellow
$PortsFile = "$ReportPath\puertos_$Timestamp.txt"
netstat -an | Select-String "LISTENING" | Out-File -FilePath $PortsFile
Write-Host "    -> Puertos guardados en: $PortsFile" -ForegroundColor Green

# Mostrar puertos principales
Write-Host "`n    Puertos LISTENING encontrados:" -ForegroundColor Cyan
netstat -an | Select-String "LISTENING" | ForEach-Object { Write-Host "    $_" -ForegroundColor Gray }

# ============================================================
# 4. ESTADO DEL TPM
# ============================================================
Write-Host "[4] Verificando TPM..." -ForegroundColor Yellow
$TPM = Get-Tpm -ErrorAction SilentlyContinue
if ($TPM) {
    $TPM | Out-File -FilePath $ReportFile -Append
    Write-Host "    TPM Presente: $($TPM.TpmPresent)" -ForegroundColor $(if($TPM.TpmPresent){'Green'}else{'Red'})
    Write-Host "    TPM Activado: $($TPM.TpmReady)" -ForegroundColor $(if($TPM.TpmReady){'Green'}else{'Red'})
}

# ============================================================
# 5. CONFIGURACIÓN DE TELEMETRÍA
# ============================================================
Write-Host "[5] Verificando telemetría..." -ForegroundColor Yellow
$Telemetry = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -ErrorAction SilentlyContinue
if ($Telemetry) {
    "Telemetría nivel: $($Telemetry.AllowTelemetry)" | Out-File -FilePath $ReportFile -Append
    Write-Host "    Nivel actual: $($Telemetry.AllowTelemetry) (0=Seguridad, 1=Básico, 2=Mejorado, 3=Completo)" -ForegroundColor $(if($Telemetry.AllowTelemetry -eq 0){'Green'}else{'Yellow'})
} else {
    "Telemetría: No configurada (valor por defecto)" | Out-File -FilePath $ReportFile -Append
}

# ============================================================
# 6. LLMNR y NetBIOS
# ============================================================
Write-Host "[6] Verificando LLMNR/NetBIOS..." -ForegroundColor Yellow
$LLMNR = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Name "EnableMulticast" -ErrorAction SilentlyContinue
if ($LLMNR) {
    "LLMNR habilitado: $($LLMNR.EnableMulticast)" | Out-File -FilePath $ReportFile -Append
}

# ============================================================
# 7. RESUMEN RÁPIDO
# ============================================================
Write-Host "`n" -ForegroundColor White
Write-Host "="*60 -ForegroundColor Cyan
Write-Host "[*] RESUMEN DE AUDITORÍA" -ForegroundColor White
Write-Host "="*60 -ForegroundColor Cyan
Write-Host "BitLocker activado: " -NoNewline
$blStatus = (Get-BitLockerVolume -MountPoint "C:" -ErrorAction SilentlyContinue).ProtectionStatus
if ($blStatus -eq "On") { Write-Host "SÍ ✓" -ForegroundColor Green } else { Write-Host "NO ✗" -ForegroundColor Red }

Write-Host "Servicios críticos activos: " -NoNewline
$badServices = @()
foreach ($svc in @("RemoteRegistry", "WinRM")) {
    if ((Get-Service $svc -ErrorAction SilentlyContinue).Status -eq "Running") { $badServices += $svc }
}
if ($badServices.Count -eq 0) { Write-Host "Ninguno ✓" -ForegroundColor Green } 
else { Write-Host "$($badServices -join ', ') ✗" -ForegroundColor Red }

Write-Host "Telemetría nivel 0: " -NoNewline
if ((Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -ErrorAction SilentlyContinue).AllowTelemetry -eq 0) 
{ Write-Host "SÍ ✓" -ForegroundColor Green } else { Write-Host "NO ✗" -ForegroundColor Red }

Write-Host "`n[*] Reporte completo guardado en: $ReportPath" -ForegroundColor Green
Write-Host "="*60 -ForegroundColor Cyan