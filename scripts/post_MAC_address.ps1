# to run pwsh ./scripts/post_MAC_address.ps1 -targethost SlaterRemote -name NewMAC -mac 001122334455 
# or pwsh ./scripts/get_MAC_addresses.ps1 -targethost SlaterLocal

param (
    [string]$targetHost,
    [string]$name,
    [string]$mac
)

# Path to config file
$configFile = Join-Path $PSScriptRoot "config.json"

if (-not (Test-Path $configFile)) {
    Write-Error "Config file not found: $configFile"
    exit 1
}

# Load config
$config = Get-Content $configFile | ConvertFrom-Json

if (-not $config.$targetHost) {
    Write-Error "Unknown target host: $targetHost"
    exit 1
}

$targetConfig = $config.$targetHost

Write-Host "TargetHost:" $targetHost
Write-Host "Config keys:" ($config.PSObject.Properties.Name -join ", ")
Write-Host "TargetConfig:" $($config.$targetHost)

$baseUri = "https://$($targetConfig.ip)/api/sonicos"
$username = $targetConfig.username
$password = $targetConfig.password

# Prepare Basic Auth header
$pair = "${username}:${password}"
$bytes = [System.Text.Encoding]::UTF8.GetBytes($pair)
$base64 = [Convert]::ToBase64String($bytes)
$headers = @{
    Authorization = "Basic $base64"
    "Content-Type" = "application/json"
}

try {
    # 1. Enter config mode with empty JSON body
    $configModeUri = "$baseUri/config-mode"
    $configModeResp = Invoke-RestMethod -Uri $configModeUri -Method Post -Headers $headers -SkipCertificateCheck
    if (-not $configModeResp.status.success) {
        Write-Error "Failed to enter config mode: $($configModeResp | ConvertTo-Json)"
        exit 1
    }
    Write-Host "Entered config mode."

    # 2. Post MAC address JSON payload
    $macPayload = @{
        address_objects = @(
            @{
                mac = @{
                    name = $name
                    address = $mac
                    zone = "LAN"
                    multi_homed = $true
                }
            }
        )
    } | ConvertTo-Json -Depth 4

    $createMacUri = "$baseUri/address-objects/mac"
    $postResp = Invoke-RestMethod -Uri $createMacUri -Method Post -Body $macPayload -Headers $headers -SkipCertificateCheck
    if (-not $postResp.status.success) {
        Write-Error "Failed to create MAC address object: $($postResp | ConvertTo-Json)"
        exit 1
    }
    Write-Host "MAC address object '$name' created."

    # 3. Commit changes with empty JSON body
    $commitUri = "$baseUri/config/pending"
    $commitResp = Invoke-RestMethod -Uri $commitUri -Method Post -Headers $headers -SkipCertificateCheck
    if (-not $commitResp.status.success) {
        Write-Error "Failed to commit changes: $($commitResp | ConvertTo-Json)"
        exit 1
    }
    Write-Host "Configuration committed successfully."
}
catch {
    Write-Error "Error: $_"
}
