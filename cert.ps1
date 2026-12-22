# A certificate your browser trusts, made with mkcert.
#   ./cert.ps1 create   make cert/cert.pem and cert/key.pem
#   ./cert.ps1 delete   remove the pair and the local CA that mkcert installed
param(
    [Parameter(Mandatory)]
    [ValidateSet('create', 'delete')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not (Get-Command mkcert -ErrorAction SilentlyContinue)) {
    throw 'mkcert: command not found'
}

function Restart-IfUp {
    if (docker compose ps -q cnt 2>$null) { docker compose restart }
}

switch ($Action) {
    'create' {
        Write-Host "mkcert adds a local CA to this computer's trust store (system and browsers)."
        Write-Host 'It is removed by: ./cert.ps1 delete'
        mkcert -install
        mkcert -cert-file cert/cert.pem -key-file cert/key.pem localhost 127.0.0.1 ::1
        Restart-IfUp
        Write-Host 'Done. Open https://localhost:8443/'
    }
    'delete' {
        Write-Host 'Removing cert/cert.pem, cert/key.pem and the local CA from the trust store.'
        Remove-Item -Force -ErrorAction SilentlyContinue cert/cert.pem, cert/key.pem
        mkcert -uninstall
        Restart-IfUp
        Write-Host 'Done. nginx uses the built-in certificate again.'
    }
}
