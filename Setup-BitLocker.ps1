# ============================================================
# CONFIGURACIÓN DE BITLOCKER
# ============================================================

param(
    [string]$RecoveryPath = "C:\BitLockerRecovery"
)

Write-Host "[*] Configuración de BitLocker" -ForegroundColor Cyan
Write-Host "="*50 -ForegroundColor Cyan

# 1. Verificar TPM
Write-Host "[1] Verificando TPM..." -ForegroundColor Yellow
$tpm = Get-Tpm
if (-not $tpm.TpmPresent) {
    Write-Host "    ✗ TPM no detectado. BitLocker requiere TPM o usar contraseña." -ForegroundColor Red
    Write-Host "    ¿Continuar con modo solo contraseña? (s/n)" -ForegroundColor Yellow
    $response = Read-Host
    if ($response -ne 's') { exit }
}

# 2. Crear carpeta para claves de recuperación
Write-Host "[2] Creando carpeta para claves de recuperación..." -ForegroundColor Yellow
New-Item -ItemType Directory -Force -Path $RecoveryPath | Out-Null

# 3. Activar BitLocker en C:
Write-Host "[3] Activando BitLocker en unidad C:..." -ForegroundColor Yellow
try {
    if ($tpm.TpmPresent) {
        # Usar TPM + PIN
        $pin = Read-Host "Ingrese un PIN numérico (mínimo 4 dígitos)" -AsSecureString
        Enable-BitLocker -MountPoint "C:" -EncryptionMethod Aes256 -TpmAndPinProtector -Pin $pin
        Write-Host "    ✓ BitLocker activado con TPM+PIN" -ForegroundColor Green
    } else {
        # Usar solo contraseña
        $password = Read-Host "Ingrese contraseña para BitLocker" -AsSecureString
        Enable-BitLocker -MountPoint "C:" -EncryptionMethod Aes256 -PasswordProtector -Password $password
        Write-Host "    ✓ BitLocker activado con contraseña" -ForegroundColor Green
    }
    
    # 4. Agregar protector de recuperación
    Add-BitLockerKeyProtector -MountPoint "C:" -RecoveryPasswordProtector
    
    # 5. Guardar clave de recuperación
    $volume = Get-BitLockerVolume -MountPoint "C:"
    $recoveryKey = $volume.KeyProtector | Where-Object {$_.KeyProtectorType -eq 'RecoveryPassword'}
    $recoveryFile = "$RecoveryPath\bitlocker_recovery_$(Get-Date -Format 'yyyyMMdd').txt"
    
    "=== BITLOCKER RECOVERY KEY ===" | Out-File -FilePath $recoveryFile
    "Fecha: $(Get-Date)" | Out-File -FilePath $recoveryFile -Append
    "Equipo: $env:COMPUTERNAME" | Out-File -FilePath $recoveryFile -Append
    "Clave de recuperación: $($recoveryKey.RecoveryPassword)" | Out-File -FilePath $recoveryFile -Append
    "=== GUARDE ESTA CLAVE EN UN LUGAR SEGURO ===" | Out-File -FilePath $recoveryFile -Append
    
    Write-Host "    ✓ Clave de recuperación guardada en: $recoveryFile" -ForegroundColor Green
    Write-Host "    [!!!] ¡IMPORTANTE! Guarde esta clave fuera del equipo cifrado" -ForegroundColor Red
    
} catch {
    Write-Host "    ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "[*] BitLocker configurado. Reinicie para que comience el cifrado." -ForegroundColor Cyan