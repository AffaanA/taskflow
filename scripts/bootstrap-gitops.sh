#!/usr/bin/env bash
# Run once after every "up": installs Argo CD, then hands the cluster over to Git.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

echo "==> Connecting to the cluster"
aws eks update-kubeconfig --name taskflow-dev --region us-east-2
kubectl get nodes

echo "==> Installing Argo CD"
# Server-side apply: Argo CD's CRDs are too big for a normal client-side apply
kubectl apply -k deploy/bootstrap/argocd --server-side --force-conflicts

echo "==> Waiting for Argo CD to be ready"
kubectl wait --for=condition=Established crd/applications.argoproj.io --timeout=120s
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s

echo "==> Handing over to Git (root app)"
kubectl apply -f deploy/bootstrap/root-app.yaml

echo "==> Done. Argo CD UI:"
echo "    kubectl -n argocd port-forward svc/argocd-server 8080:443"
echo "    then open https://localhost:8080  (user: admin)"
echo "    password: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
