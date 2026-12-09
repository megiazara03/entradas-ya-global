# Detener el script automáticamente si ocurre algún error grave
$ErrorActionPreference = "Stop"

# Ubicarse en la misma carpeta donde está guardado este archivo .ps1
Set-Location -Path $PSScriptRoot

$repoUrl = "https://github.com/megiazara03/entradas-ya-global.git"
$repoDir = Join-Path $PSScriptRoot "entradas-ya-global"

Write-Host "=== 1. Clonando repositorio principal ===" -ForegroundColor Cyan
if (-not (Test-Path $repoDir)) {
    git clone $repoUrl
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Fallo al clonar el repositorio. Verifica tu conexion o que Git este instalado."
        exit 1
    }
} else {
    Write-Host "La carpeta 'entradas-ya-global' ya existe. Omitiendo clonado..." -ForegroundColor Yellow
}

# Entrar a la carpeta del proyecto
Set-Location -Path $repoDir

Write-Host "`n=== 2. Descargando submodulos (microservicios) ===" -ForegroundColor Cyan
git submodule update --init --recursive
if ($LASTEXITCODE -ne 0) {
    Write-Error "Fallo al descargar los submodulos. Nota: En tu GitHub estos 8 repositorios aparecen como 'private'; asegurate de haber iniciado sesion en Git con permisos o de cambiarlos a publicos."
    exit 1
}

Write-Host "`n=== 3. Verificando que Docker este encendido ===" -ForegroundColor Cyan
docker info > $null 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "Docker Desktop no esta ejecutandose. Abre Docker Desktop, espera a que inicie y vuelve a correr este script."
    exit 1
}

Write-Host "`n=== 4. Descargando Cosign y generando llaves (password: admin) ===" -ForegroundColor Cyan
docker pull ghcr.io/sigstore/cosign/cosign:latest
if ($LASTEXITCODE -ne 0) {
    Write-Error "Fallo al descargar la imagen de Cosign."
    exit 1
}

$env:COSIGN_PASSWORD = "admin"
docker run --rm `
    -v "${PWD}:/work" `
    -w /work `
    -e COSIGN_PASSWORD `
    ghcr.io/sigstore/cosign/cosign:latest generate-key-pair
if ($LASTEXITCODE -ne 0) {
    Write-Error "Fallo al generar las llaves de Cosign."
    exit 1
}

Write-Host "`n=== 5. Levantando contenedores principales (docker-compose.yml) ===" -ForegroundColor Cyan
docker compose -f docker-compose.yml up -d
if ($LASTEXITCODE -ne 0) {
    Write-Error "Fallo al levantar docker-compose.yml. Revisa los logs con: docker compose -f docker-compose.yml logs"
    exit 1
}

Write-Host "`n=== 6. Levantando contenedores de Falco (docker-compose.falco.yml) ===" -ForegroundColor Cyan
docker compose -f docker-compose.falco.yml up -d
if ($LASTEXITCODE -ne 0) {
    Write-Error "Fallo al levantar docker-compose.falco.yml. Revisa los logs con: docker compose -f docker-compose.falco.yml logs"
    exit 1
}

Write-Host "`n[EXITO] Todo se clono, genero llaves y levanto correctamente." -ForegroundColor Green
docker ps