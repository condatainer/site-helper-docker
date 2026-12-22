# Switch how workers start: systemd socket activation or the sudo launcher.
#   ./switch.ps1 systemd | sudo | status
param(
    [ValidateSet('systemd', 'sudo', 'status')]
    [string]$Mode = 'status'
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
docker compose exec cnt cnt-mode $Mode
exit $LASTEXITCODE
