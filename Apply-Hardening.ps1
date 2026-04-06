# ============================================================
# HARDENING WINDOWS - APLICAR MEDIDAS DE SEGURIDAD
# ============================================================

param(
    [switch]$Force,  # Forzar cambios sin confirmación
    [switch]$DryRun  # Simular sin aplicar cambios
)

$LogFile = "C:\HardeningReport\hardening_log_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"

function Write-Log {
    param([string]$Message, [string]$Color = "White")
    $timestamp = Get-Date -Format "HH:mm:ss"
    $logMsg = "[$timestamp] $Message"
    Write-Host $logMsg -ForegroundColor $Color
    Add-Content -Path $LogFile -Value $logMsg
}

Write-Log "========================================" "Cyan"
Write-Log "INICIANDO HARDENING WINDOWS" "Cyan"
Write-Log "========================================" "Cyan"

if ($DryRun) {
    Write-Log "[DRY RUN] Modo simulación - No se aplicarán cambios" "Yellow"
}

# ============================================================
# 1. DESHABILITAR REMOTE REGISTRY
# ============================================================
Write-Log "[1] Deshabilitando Remote Registry..." "Yellow"
if (-not $DryRun) {
    try {
        Stop-Service -Name "RemoteRegistry" -Force -ErrorAction Stop
        Set-Service -Name "RemoteRegistry" -StartupType Disabled
        Write-Log "    ✓ Remote Registry deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 2. DESHABILITAR SMB v1 (CRÍTICO)
# ============================================================
Write-Log "[2] Eliminando SMBv1..." "Yellow"
if (-not $DryRun) {
    try {
        $smbState = Get-WindowsOptionalFeature -Online -FeatureName "SMB1Protocol" -ErrorAction Stop
        if ($smbState.State -eq "Enabled") {
            Disable-WindowsOptionalFeature -Online -FeatureName "SMB1Protocol" -NoRestart
            Write-Log "    ✓ SMBv1 deshabilitado" "Green"
        } else {
            Write-Log "    ✓ SMBv1 ya estaba deshabilitado" "Green"
        }
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 3. DESHABILITAR PRINT SPOOLER (si no se imprime)
# ============================================================
Write-Log "[3] Evaluando Print Spooler..." "Yellow"
$response = Read-Host "¿Este equipo imprime? (s/n) [s para mantener activo]"
if ($response -eq 'n' -and -not $DryRun) {
    try {
        Stop-Service -Name "Spooler" -Force
        Set-Service -Name "Spooler" -StartupType Disabled
        Write-Log "    ✓ Print Spooler deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
} else {
    Write-Log "    → Print Spooler se mantiene activo (equipo imprime)" "Yellow"
}

# ============================================================
# 4. DESHABILITAR WINRM
# ============================================================
Write-Log "[4] Deshabilitando WinRM..." "Yellow"
if (-not $DryRun) {
    try {
        Disable-PSRemoting -Force -ErrorAction SilentlyContinue
        Stop-Service -Name "WinRM" -Force
        Set-Service -Name "WinRM" -StartupType Disabled
        Write-Log "    ✓ WinRM deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 5. DESHABILITAR SERVICIOS XBOX
# ============================================================
Write-Log "[5] Deshabilitando servicios Xbox..." "Yellow"
$xboxServices = @("XblAuthManager", "XblGameSave", "XboxNetApiSvc", "XboxGipSvc")
if (-not $DryRun) {
    foreach ($svc in $xboxServices) {
        try {
            $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($service) {
                Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
                Set-Service -Name $svc -StartupType Disabled
                Write-Log "    ✓ $svc deshabilitado" "Green"
            }
        } catch {
            Write-Log "    ⚠ $svc no encontrado" "Gray"
        }
    }
}

# ============================================================
# 6. CONFIGURAR TELEMETRÍA A NIVEL 0 (SEGURIDAD)
# ============================================================
Write-Log "[6] Configurando telemetría nivel 0 (Seguridad)..." "Yellow"
if (-not $DryRun) {
    try {
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord
        Write-Log "    ✓ Telemetría nivel 0 configurado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 7. DESHABILITAR ID DE PUBLICIDAD
# ============================================================
Write-Log "[7] Deshabilitando ID de publicidad..." "Yellow"
if (-not $DryRun) {
    try {
        New-Item -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Force | Out-Null
        Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0 -Type DWord
        Write-Log "    ✓ ID de publicidad deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 8. DESHABILITAR SERVICIOS DE TELEMETRÍA
# ============================================================
Write-Log "[8] Deshabilitando servicios de telemetría..." "Yellow"
$telemetryServices = @("DiagTrack", "dmwappushservice", "SysMain")
if (-not $DryRun) {
    foreach ($svc in $telemetryServices) {
        try {
            $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($service) {
                Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
                Set-Service -Name $svc -StartupType Disabled
                Write-Log "    ✓ $svc deshabilitado" "Green"
            }
        } catch {
            Write-Log "    ⚠ $svc no encontrado" "Gray"
        }
    }
}

# ============================================================
# 9. DESHABILITAR LLMNR
# ============================================================
Write-Log "[9] Deshabilitando LLMNR..." "Yellow"
if (-not $DryRun) {
    try {
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Name "EnableMulticast" -Value 0 -Type DWord
        Write-Log "    ✓ LLMNR deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 10. DESHABILITAR NETBIOS EN TODOS LOS ADAPTADORES
# ============================================================
Write-Log "[10] Deshabilitando NetBIOS..." "Yellow"
if (-not $DryRun) {
    try {
        $adapters = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter "IPEnabled=True"
        foreach ($adapter in $adapters) {
            $result = $adapter.SetTcpipNetbios(2)  # 2 = Disable
            if ($result.ReturnValue -eq 0) {
                Write-Log "    ✓ NetBIOS deshabilitado en adaptador $($adapter.Description)" "Green"
            }
        }
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 11. DESHABILITAR CORTANA
# ============================================================
Write-Log "[11] Deshabilitando Cortana..." "Yellow"
if (-not $DryRun) {
    try {
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortana" -Value 0 -Type DWord
        Write-Log "    ✓ Cortana deshabilitada" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# 12. WPAD (Web Proxy Auto-Discovery)
# ============================================================
Write-Log "[12] Deshabilitando WPAD..." "Yellow"
if (-not $DryRun) {
    try {
        New-Item -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Wpad" -Force | Out-Null
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Wpad" -Name "WpadOverride" -Value 1 -Type DWord
        Write-Log "    ✓ WPAD deshabilitado" "Green"
    } catch {
        Write-Log "    ✗ Error: $($_.Exception.Message)" "Red"
    }
}

# ============================================================
# RESUMEN FINAL
# ============================================================
Write-Log "========================================" "Cyan"
Write-Log "HARDENING COMPLETADO" "Green"
Write-Log "========================================" "Cyan"
Write-Log "Log guardado en: $LogFile" "Yellow"
Write-Log "`n[!] Recomendación: Reiniciar el sistema para aplicar todos los cambios" "Cyan"
Write-Log "[!] Después del reinicio, ejecutar el script de auditoría nuevamente" "Cyan"

# Preguntar si quiere reiniciar
$restart = Read-Host "`n¿Reiniciar ahora? (s/n)"
if ($restart -eq 's') {
    Restart-Computer -Force
}