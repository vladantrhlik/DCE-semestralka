# Semestrální práce z KIV/DCE

Distribuovaný key-value store postavený na Apache ZooKeeperu s jednoduchým REST
frontendem. Zdrojové soubory obou kontejnerů jsou oddělené v adresářích `zookeeper/`
a `frontend/`; oba image vycházejí z Alpine Linuxu.

## Část 1 – Docker Compose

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

### Publikování obrazů

GitHub Actions při odeslání tagu `dce-semestralka-vX.Y.Z` publikuje oba obrazy
na GHCR. Docker Compose i Minikube používají tag `latest`.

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

Skript spustí aktuálně zvolený cluster Minikube (při prvním spuštění výchozí
cluster `minikube`) a nasadí aplikaci do namespace `dce` pomocí klienta
`kubectl`, který poskytuje Minikube.
REST API běží na `http://localhost:8080`, Swagger UI na `http://localhost:8080/docs`.
Terminál nechte otevřený. `Ctrl+C` ukončí přesměrování portu.

### Konfigurace nasazení

Každý prostředek Kubernetes má vlastní soubor v adresáři `k8s/`.

- `deployment-frontend.yml` a `service-frontend.yml` pro REST API.
- `statefulset-zookeeper.yml` a `service-zookeeper.yml` pro ZooKeeper.

Po vytvoření namespace `dce` lze manifesty použít i ručně příkazem
`minikube kubectl -- -n dce apply -k ./k8s`. Soubor
`kustomization.yaml` přenáší počet replik ze StatefulSetu do konfigurace členů
ZooKeeperu.

V Minikube byl ověřen zápis a čtení přes REST API se třemi i pěti členy
ZooKeeperu.

`minikube stop` zastaví aktuální cluster Minikube a zachová jeho data.
`minikube delete` odstraní aktuální cluster včetně dat.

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
