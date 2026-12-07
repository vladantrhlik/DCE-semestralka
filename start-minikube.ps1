$Namespace = 'dce'
$Port = 8080

function kubectl { $input | minikube kubectl -- @args }

minikube start --driver=docker --keep-context

kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -
kubectl -n $Namespace apply -k ./k8s
kubectl -n $Namespace rollout status deployment/frontend
kubectl -n $Namespace port-forward service/frontend "${Port}:5000"
