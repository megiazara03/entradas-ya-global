$keyDir = "C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps"
$keyPath = Join-Path $keyDir "cosign.key"
$pubPath = Join-Path $keyDir "cosign.pub"
$password = "admin"

$repos = @(
  "megiazara03/auth",
  "megiazara03/tickets",
  "megiazara03/checkin",
  "megiazara03/events",
  "megiazara03/notifications",
  "megiazara03/orders",
  "megiazara03/payments",
  "megiazara03/web"
)

if (-not (Test-Path $keyPath) -or -not (Test-Path $pubPath)) {
  Write-Error "No se encontraron cosign.key o cosign.pub en $keyDir"
  exit 1
}

foreach ($repo in $repos) {
  Write-Host "Configurando secrets en $repo..." -ForegroundColor Cyan
  Get-Content $keyPath -Raw | gh secret set COSIGN_PRIVATE_KEY -R $repo
  Get-Content $pubPath -Raw | gh secret set COSIGN_PUBLIC_KEY -R $repo
  gh secret set COSIGN_PASSWORD --body $password -R $repo
}

Write-Host "Listo: secrets configurados en los 8 repositorios." -ForegroundColor Green