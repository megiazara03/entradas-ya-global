# Ejecutar con:
# .\updateec2-hostv.ps1
param(
    [string]$NewHost = "98.93.100.93",
    [string]$Owner = "megiazara03"
)

$services = @(
    "auth",
    "checkin",
    "events",
    "notifications",
    "orders",
    "payments",
    "tickets",
    "web"
)

foreach ($service in $services) {
    $repo = "$Owner/$service"
    Write-Host "Updating EC2_HOST in $repo..." -ForegroundColor Cyan
    
    gh secret set EC2_HOST --body $NewHost --repo $repo
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ Updated $service" -ForegroundColor Green
    } else {
        Write-Host "  ✗ Failed on $service" -ForegroundColor Red
    }
}
