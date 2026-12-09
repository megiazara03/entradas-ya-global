# Ejecutar con:
# .\update-v.ps1
$repos = @("web", "tickets", "payments", "orders", "notifications", "events", "checkin", "auth")

foreach ($repo in $repos) {
    Write-Host "Cambiando megiazara03/$repo a privado..." -ForegroundColor Cyan
    gh repo edit "megiazara03/$repo" --visibility private --accept-visibility-change-consequences
}

Write-Host "¡Listo!" -ForegroundColor Green 