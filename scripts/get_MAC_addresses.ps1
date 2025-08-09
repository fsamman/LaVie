# to run pwsh ./scripts/get_MAC_addresses.ps1 -targethost SlaterRemote
# or pwsh ./scripts/get_MAC_addresses.ps1 -targethost SlaterLocal

param (
    [Parameter(Mandatory = $true)]
    [string]$targetHost
)

try {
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

    $baseUrl = "https://$ip/api/sonicos"

    Write-Host "Authenticating to $targetHost..."
    $authResp = curl.exe -s -k -X POST "$baseUrl/auth" `
        -H "Content-Type: application/json" `
        -H "Accept: application/json" `
        -d ('{"user":"' + $username + '", "password":"' + $password + '"}') `
        -c cookie.txt

    if (-not $authResp) {
        throw "Authentication failed or no response."
    }

    Write-Host "Fetching MAC address objects..."
    $macResp = curl.exe -s -k -b cookie.txt `
        -H "Cache-Control: no-cache" `
        "$baseUrl/address-objects/mac"

    if (-not $macResp) {
        throw "Failed to retrieve MAC address objects."
    }

    # Pretty-print JSON if python is available
    $jsonObj = $macResp | ConvertFrom-Json
    $jsonObj | ConvertTo-Json -Depth 10 | Write-Output

} catch {
    Write-Error "Error: $_"
}
