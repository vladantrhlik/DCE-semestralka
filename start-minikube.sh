#!/usr/bin/env bash

NAMESPACE=dce
PORT=8080

shopt -s expand_aliases
alias kubectl='minikube kubectl -- '

minikube start --driver=docker --keep-context

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
kubectl -n "$NAMESPACE" apply -k ./k8s
kubectl -n "$NAMESPACE" rollout status deployment/frontend
kubectl -n "$NAMESPACE" port-forward service/frontend "$PORT:5000"
