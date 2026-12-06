$ProfileName = 'dce-minikube'
$Namespace = 'dce'
$Port = 8080

function kubectl { $input | minikube kubectl -- @args }

minikube -p $ProfileName start --driver=docker --keep-context
minikube profile $ProfileName
minikube image build -t dce-zookeeper:minikube ./zookeeper
minikube image build -t dce-frontend:minikube ./frontend

kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -
kubectl -n $Namespace apply -k ./k8s
kubectl -n $Namespace rollout status deployment/frontend
kubectl -n $Namespace port-forward service/frontend "${Port}:5000"
