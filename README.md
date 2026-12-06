# Semestrální práce z KIV/DCE

Distribuovaný key-value store postavený na Apache ZooKeeperu s jednoduchým REST
frontendem. Zdrojové soubory obou kontejnerů jsou oddělené v adresářích `zookeeper/`
a `frontend/`; oba image vycházejí z Alpine Linuxu.

## Spuštění

Z kořene projektu spusťte tříuzlový ZooKeeper ensemble a jeden frontend:

```sh
docker compose pull
docker compose up -d
```

REST API je dostupné z hostitele na `http://localhost:5000`. Kontejnery ve
stejné Compose síti jej mohou volat na `http://frontend:5000`.
Swagger UI otevřete na `http://localhost:5000/docs`.

Compose definuje tříuzlový ZooKeeper ensemble; každý uzel má vlastní
pojmenovaný Docker volume. ZooKeeper uzly mají pevné identity a seznam peerů.
Chcete-li změnit počet uzlů, upravte jejich služby, `ZOO_SERVERS` ve všech
uzlech a `ZK_HOSTS` frontendu v `compose.yaml`.

Pro zastavení:

```sh
docker compose down
```

Pojmenované volumes zůstanou zachované; pro jejich odstranění je třeba spustit
`docker compose down -v`.

### Publikování do GitHub Container Registry

Workflow `.github/workflows/publish-images.yml` sestaví a publikuje oba
image do GHCR při pushnutí tagu ve tvaru `dce-semestralka-vX.Y.Z`. Například:

```sh
git tag dce-semestralka-v1.0.0
git push origin dce-semestralka-v1.0.0
```

Výsledné image budou `ghcr.io/vladantrhlik/dce-zookeeper:1.0.0` a
`ghcr.io/vladantrhlik/dce-frontend:1.0.0`; workflow zároveň aktualizuje tag
`latest`.

## Část 2 – Kubernetes v Minikube

Ve Windows spusťte Docker Desktop v režimu linuxových kontejnerů. Potřebujete
Minikube. V Bash (ve Windows například Git Bash) spusťte z kořene projektu
skript.

```bash
bash ./start-minikube.sh
```

V PowerShellu použijte tento skript.

```powershell
.\start-minikube.ps1
```

Skript spustí profil `dce-minikube`, sestaví obě image a nasadí aplikaci do
namespace `dce` pomocí klienta `kubectl`, který poskytuje Minikube.
REST API běží na `http://localhost:8080`, Swagger UI na `http://localhost:8080/docs`.
Terminál nechte otevřený. `Ctrl+C` ukončí přesměrování portu.

Spouštěcí skript nastaví `dce-minikube` jako aktivní profil Minikube. Ve druhém
terminálu Bash si nastavte alias `kubectl` pro aktuální terminál.

```bash
alias kubectl='minikube kubectl -- '
kubectl -n dce get pods,pvc
```

### Manifesty

Každý prostředek Kubernetes má vlastní soubor v adresáři `k8s/`.

- `deployment-frontend.yml` a `service-frontend.yml` pro REST API.
- `statefulset-zookeeper.yml` a `service-zookeeper.yml` pro ZooKeeper.

Po sestavení image a vytvoření namespace lze manifesty použít i ručně příkazem
`kubectl -n dce apply -k ./k8s`. Soubor `kustomization.yaml` přenáší počet replik
ze StatefulSetu do konfigurace členů ZooKeeperu.

Počet členů určuje `replicas: 3` v souboru
[`k8s/statefulset-zookeeper.yml`](k8s/statefulset-zookeeper.yml).
Po změně počtu členů použijte nový namespace. Upravte `NAMESPACE` v Bash skriptu
nebo `$Namespace` v PowerShell skriptu. Každý člen ZooKeeperu má vlastní PVC.

### Ověření

V druhém terminálu ověřte stav API, zápis a čtení.

```powershell
$kubeArgs = @('-p', 'dce-minikube', 'kubectl', '--', '-n', 'dce')
minikube @kubeArgs get pods,pvc
Invoke-RestMethod http://localhost:8080/health
$key = 'http://localhost:8080/kv/demo'
Invoke-RestMethod -Method Put -Uri $key -ContentType 'application/json' -Body '{"value":"hello"}'
Invoke-RestMethod $key
```

Pro zkoušku kvóra u tří členů spusťte
`minikube @kubeArgs scale statefulset/zookeeper --replicas=2` a po ukončení
podu `zookeeper-2` zopakujte zápis a čtení. Potom nastavte počet podů na 0,
vyčkejte na jejich ukončení a vraťte počet na 3. Po startu ověřte, že klíč
zůstal čitelný a PVC se nezměnily. `kubectl scale` mění počet běžících podů,
členství ZooKeeperu zůstává stejné.

V Minikube byly ověřeny instalace se třemi a pěti členy, funkčnost REST API,
zápis a čtení při výpadku jednoho ze tří členů a zachování dat po restartu
všech tří členů.

`minikube stop -p dce-minikube` zastaví profil a zachová jeho data.
`minikube delete -p dce-minikube` odstraní profil včetně dat.

## REST API

OpenAPI/Swagger specifikace je v souboru [`frontend/openapi.yaml`](frontend/openapi.yaml)
a Swagger UI ji načítá z `http://localhost:5000/openapi.yaml`.

- `GET /health` — stav spojení frontendu se ZooKeeperem.
- `GET /kv` — seznam klíčů.
- `GET /kv/<key>` — načtení hodnoty.
- `PUT /kv/<key>` — vytvoření nebo přepsání hodnoty; tělo požadavku musí být
  JSON (například `{"name":"Ada"}`).
- `DELETE /kv/<key>` — odstranění klíče.

Příklad zápisu a čtení:

```sh
curl -X PUT http://localhost:5000/kv/greeting \
  -H "Content-Type: application/json" -d '"hello"'
curl http://localhost:5000/kv/greeting
```
