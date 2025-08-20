#!/bin/bash

# Script pour vérifier les rolebindings et clusterrolebindings dans un cluster Kubernetes
# Usage: ./cluster-binding-check.sh --cluster <nom-du-cluster>
#        ou CLUSTER_NAME=mon-cluster ./cluster-binding-check.sh

set -e

CLUSTER_NAME="${CLUSTER_NAME:-}"
show_help() {
    echo "Usage: $0 --cluster <nom-du-cluster>"
    echo "       ou CLUSTER_NAME=mon-cluster $0"
    echo ""
    echo "Options:"
    echo "  --cluster    Nom du cluster Kubernetes à vérifier"
    echo "  --help       Afficher cette aide"
    echo ""
    echo "Variables d'environnement:"
    echo "  CLUSTER_NAME Nom du cluster Kubernetes à vérifier"
    echo ""
    echo "Exemples:"
    echo "  $0 --cluster my-cluster"
    echo "  CLUSTER_NAME=my-cluster $0"
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --cluster)
            CLUSTER_NAME="$2"
            shift 2
            ;;
        --help|-h)
            show_help
            exit 0
            ;;
        *)
            echo "Erreur: Argument inconnu '$1'"
            show_help
            exit 1
            ;;
    esac
done

if [[ -z "$CLUSTER_NAME" ]]; then
    echo "Erreur: Le nom du cluster est requis"
    echo "Utilisez --cluster <nom-du-cluster> ou définissez la variable CLUSTER_NAME"
    show_help
    exit 1
fi

echo "=== Vérification des bindings pour le cluster: $CLUSTER_NAME ==="
echo ""

echo "Vérification des RoleBindings..."
kubectl --context "$CLUSTER_NAME" get rolebindings -A -o json \
| jq -r '.items[] | [.metadata.namespace, .metadata.name, .roleRef.kind, .roleRef.name] | @tsv' \
| while IFS=$'\t' read -r NS NAME KIND RNAME; do
  if [ "$KIND" = "Role" ]; then
    kubectl --context "$CLUSTER_NAME" -n "$NS" get "$KIND" "$RNAME" >/dev/null 2>&1 || echo "[MISSING] ns=$NS  rb=$NAME  roleRef=$KIND/$RNAME"
  else
    kubectl --context "$CLUSTER_NAME" get "$KIND" "$RNAME" >/dev/null 2>&1 || echo "[MISSING] ns=$NS  rb=$NAME  roleRef=$KIND/$RNAME"
  fi
done

echo ""

echo "Vérification des ClusterRoleBindings..."
kubectl --context "$CLUSTER_NAME" get clusterrolebindings -o json \
| jq -r '.items[] | [.metadata.name, .roleRef.kind, .roleRef.name] | @tsv' \
| while IFS=$'\t' read -r NAME KIND RNAME; do
    kubectl --context "$CLUSTER_NAME" get "$KIND" "$RNAME" >/dev/null 2>&1 || echo "[MISSING] crb=$NAME  roleRef=$KIND/$RNAME"
done

echo ""
echo "=== Vérification terminée ==="
