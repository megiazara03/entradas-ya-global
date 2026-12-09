# Guía de Cosign y Falco (Pipeline y Pruebas Locales)

---

## 1. Cosign (Firma y Verificación de Imágenes / Artefactos)

### ¿Para qué sirve una firma?
Una firma digital (como la de **Cosign** en tu pipeline) sirve para dar **garantía criptográfica** de quién creó la imagen y de que **nadie la alteró** desde que salió de tu CI/CD.

### Cómo instalar Cosign y generar las llaves
1. **Con `winget` (Windows)**:
   ```powershell
   winget install Sigstore.Cosign
   ```
2. **Con Docker** (te pedirá contraseña para proteger la llave privada):
   ```powershell
   docker run --rm -it -v "${PWD}:/work" -w /work cgr.dev/chainguard/cosign:latest generate-key-pair
   ```

### Secrets en GitHub (`gh secret set`)
Guarda las llaves generadas (`cosign.key`, `cosign.pub`) y su contraseña en los 8 repositorios:
- `COSIGN_PASSWORD`
- `COSIGN_PRIVATE_KEY`
- `COSIGN_PUBLIC_KEY`

```powershell
$keyPath = "C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps\cosign.key"
$pubPath = "C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps\cosign.pub"

foreach ($r in @("auth","checkin","events","notifications","orders","payments","tickets","web")) {
  Get-Content $keyPath -Raw | gh secret set COSIGN_PRIVATE_KEY -R "megiazara03/$r"
  Get-Content $pubPath -Raw | gh secret set COSIGN_PUBLIC_KEY -R "megiazara03/$r"
  gh secret set COSIGN_PASSWORD -R "megiazara03/$r" -b ""
}
```

### ¿Cómo se obtiene el Digest de la imagen?
```bash
DIGEST=$(docker inspect --format='{{index .RepoDigests 0}}' "${{ env.IMAGE_NAME }}:latest")
```

### ¿Cómo sabemos si una imagen fue firmada?
Desde `C:\Users\Usuario\Documents\m3\er`:
```powershell
. .\verify.ps1
Verify-Image
```

---

## 2. Falco (Detección de Amenazas en Tiempo de Ejecución)

**Falco** monitorea las llamadas al sistema (*syscalls*) del kernel de Linux en tiempo real para detectar comportamientos sospechosos dentro de los contenedores.

### Alcance de las pruebas de shell
- **Funciona en**: `entradasya-tickets` y `entradasya-events` (tienen `/bin/sh`).
- **No funciona en Servicios Distroless** (`auth`, `notifications`, `checkin`, `payments`, `web`): no tienen shell (`sh`/`bash`), lo cual es una ventaja de seguridad.

### Levantar, ver interfaz web y detener Falco
```powershell
# Levantar el entorno con Falco
docker compose -f docker-compose.falco.yml up -d

# Ver alertas de Falco en tiempo real por consola
docker logs -f falco

# Ver alertas, comandos ejecutados y errores en la interfaz web (Falcosidekick UI)
# Abre en tu navegador: http://localhost:<PUERTO> (ej. 2802)
# Usuario: admin | Contraseña: admin

# Detener y limpiar
docker compose -f docker-compose.falco.yml down
```

### Pruebas de inspección y reglas personalizadas (2 pruebas)

1. **Prueba 1 (`entradasya-events`)** — Alerta por shell interactivo y lectura de `/etc/shadow`:
   ```powershell
   docker exec -it entradasya-events sh -c "cat /etc/shadow; id; ls -la /app"
   ```
   - **Qué detecta Falco**: dispara la alerta **`Terminal shell in container`**, avisando que se ejecutó una shell con el comando `cat /etc/shadow; id; ls -la /app` dentro del contenedor `entradasya-events`.

2. **Prueba 2 (`entradasya-tickets`)** — Regla personalizada (`reglas_entradasya.yaml`):
   ```powershell
   docker cp "C:\Users\Usuario\Documents\m3\er\reglas_entradasya.yaml" entradasya-falco:/etc/falco/rules.d/reglas_entradasya.yaml
   docker restart entradasya-falco
   docker logs entradasya-falco --tail 25
   docker exec entradasya-tickets sh -c "echo 'prueba' > /app/storage/test.txt"
   ```
   - **Qué detecta Falco**: dispara la regla personalizada (**Modificación de código en EntradasYa**) en nivel **Critical**, detectando la escritura en `/app/storage/test.txt` dentro de `entradasya-tickets` con el comando `sh -c echo 'prueba' > /app/storage/test.txt`.
