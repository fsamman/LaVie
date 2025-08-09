# to run pwsh ./scripts/delete_MAC_address.ps1 -targethost SlaterRemote -name Device2
# or pwsh ./scripts/delete_MAC_address.ps1 -targethost SlaterLocal -name Device2

param (
    [Parameter(Mandatory = $true)]
    [string]$targetHost,

    [Parameter(Mandatory = $true)]
    [string]$name
)

if (Test-Path "cookie.txt") { Remove-Item "cookie.txt" -Force }

try {
    # Load config file
    $configPath = Join-Path $PSScriptRoot "config.json"
    if (-not (Test-Path $configPath)) {
        throw "Config file not found: $configPath"
    }

    $config = Get-Content -Raw -Path $configPath | ConvertFrom-Json

    if (-not $config.PSObject.Properties.Name -contains $targetHost) {
        throw "Host '$targetHost' not found in config.json"
    }

    $hostConfig = $config.$targetHost
    $ip = $hostConfig.ip
    $username = $hostConfig.username
    $password = $hostConfig.password

    $baseUri = "https://$ip/api/sonicos"

    Write-Host "Authenticating to $targetHost..."
    $authResp = curl.exe -s -k -X POST "$baseUri/auth" `
        -H "Content-Type: application/json" `
        -H "Accept: application/json" `
        -d ('{"user":"' + $username + '", "password":"' + $password + '"}') `
        -c cookie.txt

    if (-not $authResp) {
        throw "Authentication failed or no response."
    }

    Write-Host "Entering config mode..."
    $configModeResp = curl.exe -s -k -X POST "$baseUri/config-mode" `
        -H "Content-Type: application/json" `
        -H "Accept: application/json" `
        -b cookie.txt

    $configModeJson = $configModeResp | ConvertFrom-Json
    if (-not $configModeJson.status.success) {
        throw "Failed to enter config mode: $($configModeResp)"
    }
    Write-Host "Entered config mode."

    Write-Host "Deleting MAC address object '$name'..."
    $deleteUri = "$baseUri/address-objects/mac/name/$name"
    Write-Host "Delete URI: $deleteUri"
    $deleteResp = curl.exe -s -k -X DELETE $deleteUri `
        -H "Content-Type: application/json" `
        -H "Accept: application/json" `
        -b cookie.txt

    $deleteJson = $deleteResp | ConvertFrom-Json
    if (-not $deleteJson.status.success) {
        throw "Failed to delete MAC address object: $($deleteResp)"
    }
    Write-Host "MAC address object '$name' deleted."

    Write-Host "Committing changes..."
    $commitResp = curl.exe -s -k -X POST "$baseUri/config/pending" `
        -H "Content-Type: application/json" `
        -H "Accept: application/json" `
        -b cookie.txt

    $commitJson = $commitResp | ConvertFrom-Json
    if (-not $commitJson.status.success) {
        throw "Failed to commit changes: $($commitResp)"
    }
    Write-Host "Configuration committed successfully."

} catch {
    $errorMessage = $_.Exception.Message

    # Try to detect JSON inside the error message
    if ($errorMessage -match "(\{.*\})") {
        $jsonString = $matches[1] | ConvertFrom-Json
        Write-Error ("Failed to delete MAC address object: " + ($jsonString | ConvertTo-Json -Depth 10))
    }
    else {
        Write-Error "Failed to delete MAC address object: $errorMessage"
    }
} finally {
    # Always cleanup, even if there was an error
    if (Test-Path "cookie.txt") { Remove-Item "cookie.txt" -Force }
}