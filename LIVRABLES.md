# Livrables — Gestion de produits

Les commandes ci-dessous sont prévues pour PowerShell, depuis la racine du dépôt. Remplissez d'abord `DOCKERHUB_USER` dans `.env` avec votre nom d'utilisateur Docker Hub. Le mot de passe MySQL `root` est imposé par `php/www/connect.php` et convient uniquement à ce TP local.

## 1. Docker et Docker Compose

Construire les deux images et démarrer les services :

```powershell
docker compose build
docker compose up -d
docker compose ps
curl.exe -I http://localhost:8080
```

La page d'authentification doit répondre en HTTP. Connectez-vous avec `admin` / `password`. Pour changer le port ou le tag, modifiez `WEB_PORT` ou `APP_VERSION` dans `.env`, puis relancez `docker compose up -d --build`.

Les données MySQL persistent dans `db_data` et les photos ajoutées dans `uploads_data`. Le dump `database/gestion_produits.sql` est importé automatiquement lors de l'initialisation du volume MySQL. Un volume DB déjà initialisé n'est pas réimporté.

Publication Docker Hub :

```powershell
docker login --username VOTRE_NOM_DOCKERHUB
docker compose build
docker compose push
```

Remplacez `VOTRE_NOM_DOCKERHUB` par la même valeur que `DOCKERHUB_USER`. Les images publiées sont :

- `https://hub.docker.com/r/DOCKERHUB_USER/gestion-produits-web`
- `https://hub.docker.com/r/DOCKERHUB_USER/gestion-produits-db`

Remplacez `DOCKERHUB_USER` dans ces URL par votre nom d'utilisateur Docker Hub.

## 2. Déploiement Minikube

Les manifests Kubernetes utilisent des tags locaux (`gestion-produits-web:1.0` et `gestion-produits-db:1.0`) pour que `kubectl apply -f k8s/` soit directement exécutable. Après avoir renseigné `.env`, construisez les images Compose, créez leurs alias locaux puis importez-les dans Minikube :

```powershell
docker compose build
$dockerHubUser = (Select-String -Path .env -Pattern '^DOCKERHUB_USER=').Line.Split('=', 2)[1]
docker tag "$dockerHubUser/gestion-produits-web:1.0" gestion-produits-web:1.0
docker tag "$dockerHubUser/gestion-produits-db:1.0" gestion-produits-db:1.0
minikube start
minikube image load gestion-produits-web:1.0
minikube image load gestion-produits-db:1.0
kubectl apply -f k8s/
kubectl get pods,svc,pvc
kubectl scale deployment gestion-produits --replicas=3
minikube service gestion-produits --url
```

Ouvrez l'URL retournée et connectez-vous. Le service `db` est un ClusterIP utilisé par l'application ; le service web est exposé en NodePort `30080`. Les deux PVC demandent `1Gi` en `ReadWriteOnce`. L'init container copie les photos de l'image web sur le volume partagé sans écraser celles déjà présentes.

Pour montrer la répartition des requêtes, envoyez plusieurs requêtes à l'URL affichée par Minikube, puis consultez les journaux Apache de tous les pods :

```powershell
$url = (minikube service gestion-produits --url | Select-Object -First 1)
1..12 | ForEach-Object { curl.exe -s -o NUL $url }
kubectl logs -l app=gestion-produits --prefix=true --tail=50
```

Les lignes de requêtes doivent apparaître avec des préfixes de pods différents.

## 3. Pipeline GitHub Actions

Le dépôt fourni est hébergé sur GitLab ; ce workflow ne s'exécutera que depuis un dépôt GitHub. Importez ou répliquez le projet dans un dépôt GitHub. La branche fournie est `master`, et le workflow écoute les pushs sur `master`. Le fichier `.env` est ignoré par Git et ne doit pas être publié.

1. Sur GitHub, ajoutez les secrets du dépôt dans **Settings > Secrets and variables > Actions** :
   - `DOCKERHUB_USER` : nom d'utilisateur Docker Hub ;
   - `DOCKERHUB_TOKEN` : access token Docker Hub (ne mettez pas votre mot de passe dans le dépôt).
2. Créez et démarrez un runner dans **Settings > Actions > Runners > New self-hosted runner**. Suivez les commandes générées par GitHub sur la machine qui héberge Minikube. Laissez le processus `run.cmd` actif (ou installez le runner comme service).
3. Le compte Windows/Linux qui exécute le runner doit avoir `kubectl` dans son `PATH`, son contexte configuré vers le cluster Minikube, et le déploiement `gestion-produits` doit déjà exister. Pour tester sous ce même compte : `kubectl get nodes` et `kubectl get deployment gestion-produits`.
4. Commitez les fichiers livrables puis poussez la branche `master` vers GitHub. Le workflow `.github/workflows/deploy.yml` construit et pousse les deux images avec le tag du commit, puis remplace l'image du conteneur web et attend le rollout. Les images Docker Hub doivent être publiques pour que Minikube les récupère sans secret de registre.

## Captures et démonstration à remettre

- Docker : `docker compose ps`, réponse `curl.exe -I`, écran de connexion et page après authentification.
- Kubernetes : `kubectl get pods,svc,pvc`, URL du service, et journaux montrant des requêtes sur plusieurs pods.
- CI/CD : exécution réussie du workflow (build, push et deploy), puis `kubectl rollout status deployment/gestion-produits`.
- Enregistrez une courte vidéo commentée des démonstrations, puis envoyez les fichiers et les captures à `anthony@avalone-fr.com` avant le **13/12/2026 à 23h59**.
