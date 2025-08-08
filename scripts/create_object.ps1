<#
.SYNOPSIS
Creates MAC address object after authentication
#>

# Load authentication
. ./scripts/auth.ps1
if (-not (auth)) { exit 1 }

# Configuration
$params = @{
    Uri     = "https://192.168.1.99/api/sonicos/address-objects/mac"
    Headers = @{ "Content-Type" = "application/json" }
    Body    = @{
        mac = @{
            name        = "IT-fsamman-Wireless"
            zone        = "LAN"
            address     = "7E7B98F87D90"
            multi_homed = $true
        }
    } | ConvertTo-Json -Depth 5
    WebSession = (Import-Clixml -Path "./config/cookie.txt")
    SkipCertificateCheck = $true
}

# Create object
try {
    $response = Invoke-RestMethod @params -Method Post
    if ($response.status.success) {
        Write-Host "✅ Object created successfully" -ForegroundColor Green
    } else {
        Write-Host "❌ Creation failed: $($response.status.info.message)" -ForegroundColor Red
    }
}
catch {
    Write-Host "⚠️ API error: $_" -ForegroundColor Yellow
}