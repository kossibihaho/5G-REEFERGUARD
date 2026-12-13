
#!/usr/bin/env bash

set -euo pipefail

# Project configuration
NAMESPACE="reeferguard"

# Locate the project root
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "========================================"
echo "5G-REEFERGUARD - Monitoring Deployment"
echo "========================================"

# Step 1: Check Kubernetes connectivity
echo "[1/7] Checking Kubernetes cluster..."
kubectl cluster-info

# Step 2: Create namespace
echo "[2/7] Creating namespace..."
kubectl apply -f kubernetes/namespace.yaml

# Step 3: Create Prometheus ConfigMap
echo "[3/7] Configuring Prometheus..."
kubectl create configmap prometheus-config \
  --from-file=prometheus.yml=monitoring/prometheus/prometheus.yml \
  -n "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

# Step 4: Create Grafana ConfigMaps
echo "[4/7] Configuring Grafana..."

# Prometheus datasource
kubectl create configmap grafana-datasource \
  --from-file=datasource.yaml=monitoring/grafana/datasource.yaml \
  -n "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

# Dashboard provider
kubectl create configmap grafana-dashboard-provider \
  --from-file=dashboard-provider.yaml=monitoring/grafana/dashboard-provider.yaml \
  -n "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -


# Infrastructure dashboard
kubectl create configmap grafana-dashboards \
  --from-file=infrastructure.json=monitoring/grafana/dashboards/infrastructure.json \
  -n "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply --server-side -f -

# Step 5: Deploy applications
echo "[5/7] Deploying Prometheus and Grafana..."
kubectl apply -f kubernetes/deployments/prometheus.yaml
kubectl apply -f kubernetes/deployments/grafana.yaml

# Step 6: Create services
echo "[6/7] Creating Kubernetes services..."
kubectl apply -f kubernetes/services/prometheus-service.yaml
kubectl apply -f kubernetes/services/grafana-service.yaml

# Step 7: Check deployments
echo "[7/7] Checking deployments..."

kubectl rollout status deployment/prometheus \
  -n "$NAMESPACE" --timeout=300s

kubectl rollout status deployment/grafana \
  -n "$NAMESPACE" --timeout=300s

kubectl get pods,services,configmaps -n "$NAMESPACE"

echo "========================================"
echo "Monitoring deployment completed!"
echo "========================================"

echo "Prometheus access:"
echo "kubectl port-forward --address 0.0.0.0 svc/prometheus 9090:9090 -n $NAMESPACE"

echo "Grafana access:"
echo "kubectl port-forward --address 0.0.0.0 svc/grafana 3000:3000 -n $NAMESPACE"
