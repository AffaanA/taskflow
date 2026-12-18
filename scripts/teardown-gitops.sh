#!/usr/bin/env bash
# Run BEFORE "down": removes everything Kubernetes created in AWS (load balancers),
# because Terraform doesn't know about them and can't destroy them.
set -euo pipefail

echo "==> Pausing Argo CD so it doesn't recreate what we delete"
kubectl -n argocd scale statefulset argocd-application-controller --replicas=0

echo "==> Deleting all Ingresses (the controller then deletes their ALBs)"
kubectl delete ingress --all -A --timeout=5m

echo "==> Checking AWS: no Kubernetes-made load balancers left"
left=$(aws elbv2 describe-load-balancers --region us-east-2 \
  --query "length(LoadBalancers[?starts_with(LoadBalancerName, 'k8s-')])" --output text)
if [ "$left" != "0" ]; then
  echo "!! $left load balancer(s) still exist; wait a minute and run this script again"
  exit 1
fi
echo "==> Clean. Safe to run the 'down' workflow."
