#!/usr/bin/env bash

set -euo pipefail

NAMESPACE="reeferguard"
IMAGE="reeferguard/iot-api:local"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

echo "[1/6] Checking Kubernetes..."
kubectl cluster-info
kubectl apply -f kubernetes/namespace.yaml

echo "[2/6] Building FastAPI image..."
docker build -t "$IMAGE" -f applications/iot/Dockerfile.api applications/iot/

echo "[3/6] Loading image into Minikube..."
minikube image load "$IMAGE"

echo "[4/6] Checking database secret..."
if ! kubectl get secret iot-db-secret -n "$NAMESPACE" >/dev/null 2>&1; then
    read -rsp "PostgreSQL password: " DB_PASSWORD
    echo
    if [ -z "$DB_PASSWORD" ]; then
        echo "Password is required."
        exit 1
    fi
    printf '%s' "$DB_PASSWORD" | kubectl create secret generic iot-db-secret -n "$NAMESPACE" --from-file=DB_PASSWORD=/dev/stdin
    unset DB_PASSWORD
fi

echo "[5/6] Deploying FastAPI..."
kubectl apply -f kubernetes/deployments/iot-api.yaml
kubectl apply -f kubernetes/services/iot-api-service.yaml
kubectl rollout restart deployment/iot-api -n "$NAMESPACE"

echo "[6/6] Checking deployment..."
kubectl rollout status deployment/iot-api -n "$NAMESPACE" --timeout=180s

kubectl get pods,svc -n "$NAMESPACE"

echo "FastAPI deployment completed!"
