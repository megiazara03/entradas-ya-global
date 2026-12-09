# Guía de Despliegue en Kubernetes (AWS EKS) - EntradasYa

Esta guía resume paso a paso cómo replicar el despliegue de **EntradasYa** en AWS EKS.

## 1. Requisitos previos
- **AWS CLI** y **`eksctl`** instalados.
- **GitHub CLI (`gh`)** autenticado.
- **Secrets en GitHub** (en los 8 repositorios: `auth`, `checkin`, `events`, `notifications`, `orders`, `payments`, `tickets`, `web`):
  - `DOCKERHUB_USERNAME` (`topicos2025`)
  - `DOCKERHUB_TOKEN`
  - `AWS_ACCESS_KEY_ID`
  - `AWS_SECRET_ACCESS_KEY`
  - `KUBE_CONFIG` (contenido de `~/.kube/config` codificado en Base64)

## 2. Crear el clúster EKS en AWS (Free Tier `t3.micro`)
> **Nota**: En cuentas restringidas a Free Tier, usar `--node-type t3.micro` (cada nodo `t3.micro` admite máximo 4 pods).

```powershell
$env:AWS_ACCESS_KEY_ID="<TU_ACCESS_KEY>"
$env:AWS_SECRET_ACCESS_KEY="<TU_SECRET_KEY>"
$env:AWS_DEFAULT_REGION="us-east-1"

eksctl create cluster --name entradasya --region us-east-1 --nodegroup-name workers --node-type t3.micro --nodes 2 --managed
```

## 3. Generar `kubeconfig` y actualizar `KUBE_CONFIG` en GitHub
```powershell
eksctl utils write-kubeconfig --cluster entradasya --region us-east-1
$kubeB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\.kube\config"))

foreach ($r in @("auth","checkin","events","notifications","orders","payments","tickets","web")) {
  gh secret set KUBE_CONFIG -R "megiazara03/$r" -b $kubeB64
}
```

## 4. Desplegar los servicios en Kubernetes
El archivo [k8s-entradasya.yaml](file:///C:/Users/Usuario/Documents/m3/er/deploy/k8s-entradasya.yaml) contiene los `Deployment` y `Service` de los 8 microservicios usando las imágenes `topicos2025/entradasya-<servicio>:latest` y exponiendo `entradasya-web` con `type: LoadBalancer`.

```powershell
kubectl apply -f "C:\Users\Usuario\Documents\m3\er\deploy\k8s-entradasya.yaml"
kubectl get svc entradasya-web
kubectl get pods
```

*(Si usas 2 nodos `t3.micro` y solo quieres probar la web sin base de datos, escala los backends a 0 para liberar slots de pods: `kubectl scale deployment entradasya-auth entradasya-events entradasya-checkin entradasya-orders entradasya-payments entradasya-tickets --replicas=0`).*

## 5. Eliminar el clúster EKS (para evitar costos)
```powershell
eksctl delete cluster --name entradasya --region us-east-1
```

## 6. Respaldo de pipelines originales de K8s
Los 8 archivos `pipeline.yml` configurados con el Stage 7 para **K8S AWS (EKS)** quedaron respaldados en la carpeta local:
- `C:\Users\Usuario\Documents\m3\er\pipelines-k8s-backup\` (`<servicio>-pipeline.yml`)

