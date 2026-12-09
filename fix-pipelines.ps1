# Ejecutar con: .\fix-pipelines.ps1
$owner = "megiazara03"
$repos = @("web", "tickets", "payments", "orders", "notifications", "events", "checkin", "auth")
$workDir = Join-Path $env:TEMP "fix-cicd-workflows"

if (Test-Path $workDir) {
    Remove-Item -Recurse -Force $workDir
}
New-Item -ItemType Directory -Path $workDir | Out-Null

foreach ($repo in $repos) {
    Write-Host "=== Procesando $owner/$repo ===" -ForegroundColor Cyan
    $repoPath = Join-Path $workDir $repo

    gh repo clone "$owner/$repo" $repoPath -- --quiet
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "No se pudo clonar $owner/$repo. Saltando..."
        continue
    }

    $workflowsDir = Join-Path $repoPath ".github\workflows"
    if (-not (Test-Path $workflowsDir)) {
        Write-Host "Sin carpeta .github/workflows en $repo" -ForegroundColor Yellow
        continue
    }

    $files = Get-ChildItem -Path $workflowsDir -Include "*.yml", "*.yaml" -Recurse
    $changed = $false

    foreach ($file in $files) {
        $content = Get-Content -Path $file.FullName -Raw
        $updated = $content.Replace("docker-image-auth", "docker-image-$repo").Replace("auth-image.tar", "$repo-image.tar")

        if ($updated -ne $content) {
            Set-Content -Path $file.FullName -Value $updated -NoNewline
            Write-Host "Actualizado: $($file.Name) -> docker-image-$repo / $repo-image.tar" -ForegroundColor Green
            $changed = $true
        }
    }

    if ($changed) {
        Push-Location $repoPath
        git add .github/workflows
        git commit -m "fix(ci): use repo-specific image artifact name for $repo"
        git push
        Pop-Location
        Write-Host "Cambios subidos en $owner/$repo" -ForegroundColor Green
    } else {
        Write-Host "Sin cambios necesarios en $repo" -ForegroundColor DarkGray
    }
}

Write-Host "¡Proceso terminado!" -ForegroundColor Green