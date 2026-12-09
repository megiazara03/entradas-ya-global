# Guía de Cosign y Falco (Pipeline y Pruebas Locales)

---

## 1. Cosign (Firma y Verificación de Imágenes / Artefactos)

### ¿Cómo funciona en el pipeline (Stage 4)?
En el **Stage 4 (`Scan Image`)**, **Cosign** garantiza la integridad y autenticidad del artefacto/imagen antes de subirlo a Docker Hub o desplegarlo:
1. **Firma**: usa la llave privada (`cosign.key`) para generar una firma criptográfica (`*.sig`) del artefacto de imagen (`/tmp/<servicio>-image.tar` o la imagen en el registro).
2. **Verificación**: usa la llave pública (`cosign.pub`) para comprobar que la firma es válida y que la imagen no fue alterada.
3. **Evidencia**: guarda el resultado en `reports/cosign-report.json` (subido como artefacto en GitHub Actions).

Comandos ejecutados en el pipeline:
```bash
export COSIGN_PASSWORD=""
cosign generate-key-pair
cosign sign-blob --yes --key cosign.key /tmp/<servicio>-image.tar --output-signature reports/<servicio>-image.sig
cosign verify-blob --key cosign.pub --signature reports/<servicio>-image.sig /tmp/<servicio>-image.tar
```

### Cómo guardar tus llaves locales (`cosign.key` y `cosign.pub`) en GitHub Secrets
Si generaste tus llaves en `C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps\`:
- `cosign.key` (llave privada)
- `cosign.pub` (llave pública)

Puedes cargarlas en los 8 repositorios con `gh secret set`:
```powershell
$keyPath = "C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps\cosign.key"
$pubPath = "C:\Users\Usuario\AppData\Local\Microsoft\WindowsApps\cosign.pub"

foreach ($r in @("auth","checkin","events","notifications","orders","payments","tickets","web")) {
  Get-Content $keyPath -Raw | gh secret set COSIGN_PRIVATE_KEY -R "megiazara03/$r"
  Get-Content $pubPath -Raw | gh secret set COSIGN_PUBLIC_KEY -R "megiazara03/$r"
  gh secret set COSIGN_PASSWORD -R "megiazara03/$r" -b ""
}
```

### Cómo probar Cosign localmente con Docker
```powershell
# Firmar un archivo o tarball de imagen localmente
docker run --rm -v "${PWD}:/work" -w /work -e COSIGN_PASSWORD="" gcr.io/projectsigstore/cosign:latest sign-blob --yes --key cosign.key mi-imagen.tar --output-signature mi-imagen.sig

# Verificar la firma
docker run --rm -v "${PWD}:/work" -w /work gcr.io/projectsigstore/cosign:latest verify-blob --key cosign.pub --signature mi-imagen.sig mi-imagen.tar
```

---

## 2. Falco (Detección de Amenazas en Tiempo de Ejecución)

**Falco** monitorea las llamadas al sistema (*syscalls*) del kernel de Linux en tiempo real para detectar comportamientos sospechosos dentro de los contenedores (shells interactivos, lectura de archivos sensibles como `/etc/shadow`, escalación de privilegios, etc.).

### Levantar y detener Falco con Docker Compose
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

### Pruebas de inspección y lectura dentro de contenedores

1. **Prueba 1 (`entradasya-events`)** — Lectura de `/etc/shadow` y verificación de usuario no-root:
   ```powershell
   docker exec -it entradasya-events sh -c "cat /etc/shadow; id; ls -la /app"
   ```
   - **Qué ocurre**: `entradasya-events` corre como `appuser` (no-root), por lo que `cat /etc/shadow` falla por permisos (`Permission denied`), pero **Falco** igual genera una alerta de seguridad por intentar abrir `/etc/shadow` y por ejecutar un shell (`sh`) dentro del contenedor.

2. **Prueba 2 (`entradasya-tickets`)** — Inspección de usuario, almacenamiento y procesos:
   ```powershell
   docker exec -it entradasya-tickets sh -c "whoami; ls -la /app /app/storage; ps aux"
   ```
   - **Qué ocurre**: confirma que el proceso corre como `appuser`, que `/app/storage` tiene permisos de escritura para ese usuario, y **Falco** registra la ejecución de un shell interactivo dentro del contenedor.

3. **Prueba 3 (`entradasya-postgres`)** — Lectura de `/etc/shadow` en contenedor de base de datos:
   ```powershell
   docker exec -it entradasya-postgres sh -c "id; cat /etc/shadow > /dev/null"
   ```
   - **Qué ocurre**: **Falco** detecta inmediatamente el acceso a `/etc/shadow` (*Read sensitive file untrusted*) y la apertura de shell en el contenedor de base de datos.
