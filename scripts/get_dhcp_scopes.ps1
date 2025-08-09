# to run pwsh ./scripts/get_dhcp_scopes.ps1 -targethost SlaterRemote
# or pwsh ./scripts/get_dhcp_scopes.ps1 -targethost SlaterLocal

param (
    [Parameter(Mandatory=$true)]
    [string]$targetHost
)

# Load config
$configPath = Join-Path $PSScriptRoot "config.json"
$config = Get-Content -Raw -Path $configPath | ConvertFrom-Json

$username = $config.username
$password = $config.password

# Lookup IP by host name
if (-not $config.hosts.PSObject.Properties.Name -contains $targetHost) {
    Write-Error "Host '$targetHost' not found in config.json"
    exit 1
}

$ip = $config.hosts.$targetHost

# Authenticate and save cookies
curl.exe -k -X POST "https://$ip/api/sonicos/auth" `
    -H "Content-Type: application/json" `
    -H "Accept: application/json" `
    -d ('{"user":"' + $username + '", "password":"' + $password + '"}') `
    -c cookie.txt

# Get DHCP scopes
curl.exe -k -b cookie.txt `
    -H "Cache-Control: no-cache" `
    "https://$ip/api/sonicos/dhcp-server/ipv4/scopes/static" `
    | python -m json.tool
