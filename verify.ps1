function Verify-Image {
    $keyDir = "C:\Users\Usuario\Desktop\m3-loca\newsingnatura"
    $target = "topicos2025/entradasya-auth:latest"  # <-- Cambia aquí el único repo que quieres revisar

    Write-Host "Verificando firma de: $target" -ForegroundColor Cyan

    docker run --rm `
        -v "${keyDir}:/work" `
        -w /work `
        cgr.dev/chainguard/cosign:latest verify --key cosign.pub $target

    if ($LASTEXITCODE -eq 0) {
        Write-Host "`n[OK] La imagen :latest ESTA FIRMADA y su firma es valida." -ForegroundColor Green
    } else {
        Write-Host "`n[ERROR] La imagen :latest NO esta firmada o la firma no coincide con cosign.pub." -ForegroundColor Red
    }
}