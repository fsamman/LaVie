<#
.SYNOPSIS
Authenticates to SonicWall firewall and saves session cookie
.DESCRIPTION
Returns $true if successful, $false otherwise. Cookie is saved to ./config/cookie.txt
#>

param (
    [string]$SonicWallURL = "https://192.168.1.99",
    [string]$CredentialFile = "./config/creds.encrypted.xml"
)

# 1. Load or prompt for credentials
if (Test-Path $CredentialFile) {
    $creds = Import-Clixml -Path $CredentialFile
} else {
    $creds = Get-Credential -Message "Enter SonicWall admin credentials"
    $creds | Export-Clixml -Path $CredentialFile -Force
    Write-Host "Credentials saved encrypted to $CredentialFile" -ForegroundColor Cyan
}

# 2. Build authentication payload
$authBody = @{
    user = $creds.UserName
    password = $creds.GetNetworkCredential().Password
} | ConvertTo-Json

# 3. Send authentication request
try {
    $response = Invoke-RestMethod -Uri "$SonicWallURL/api/sonicos/auth" `
        -Method Post `
        -Body $authBody `
        -ContentType "application/json" `
        -SkipCertificateCheck `
        -SessionVariable session `
        -ErrorAction Stop

    # 4. Save session cookie
    $session.Cookies.GetCookies($SonicWallURL) | Export-Clixml -Path "./config/cookie.txt" -Force

    # 5. Verify success
    if ($response.status.success -eq $true) {
        Write-Host "✅ Authentication successful" -ForegroundColor Green
        return $true
    } else {
        Write-Host "❌ Authentication failed: $($response.status.info.message)" -ForegroundColor Red
        return $false
    }
}
catch {
    Write-Host "⚠️ Connection error: $_" -ForegroundColor Yellow
    return $false
}