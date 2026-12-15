# Fiche de soutenance — Inception of Things

> Source : fiche de correction **42 EvalHub** — <https://www.42evalhub.com/spec/inception-of-things>
> Objectif : répondre aux questions de l'évaluateur, montrer les bons objets, et expliquer chaque sortie sans hésiter.
>
> **État du dépôt** : `p1`, `p2`, `p3` et `bonus` sont présents.

---

## 0. Comment se déroule la correction

| Étape | Ce que l'évaluateur fait |
|---|---|
| **Préliminaires** | vérifie que le groupe est présent, que le dépôt Git est cloné sur la machine, que les dossiers `p1`, `p2`, `p3` existent |
| **Questions globales** | demande d'expliquer K3s, Vagrant, K3d, la CI et Argo CD |
| **Partie 1** | lit le `Vagrantfile`, entre dans les VM, vérifie le cluster K3s |
| **Partie 2** | lit le `Vagrantfile`, vérifie les 3 applications et l'Ingress par `Host` |
| **Partie 3** | vérifie les namespaces, Argo CD, le dépôt GitHub, Docker Hub, le passage `v1` → `v2` |
| **Bonus** | uniquement si tout le mandatory est parfait : GitLab local et GitOps avec GitLab |

Règles importantes :

- **Aucun travail / mauvais fichiers / mauvais dossier** → note 0, la correction s'arrête.
- **Triche** → `-42`.
- La soutenance se fait **sur la VM 42 / la machine du groupe**, avec le dépôt cloné. Vérifie que VirtualBox et Vagrant y fonctionnent.
- Si un point de la partie 1 ou 2 ne fonctionne pas, **la correction s'arrête**. D'où l'importance de la routine de pré-vérification (§ 11).

---

## 1. Questions globales (obligatoires)

L'évaluateur demande d'expliquer **simplement** quatre choses. Voici des réponses courtes, justes, et suffisantes.

### 1.1 « Explique-moi le fonctionnement de base de K3s »

> **Réponse modèle :**
>
> K3s est une **distribution Kubernetes certifiée et légère**, créée par Rancher. Elle tient dans un **binaire unique** qui embarque le control plane (API server, scheduler, controller-manager, stockage SQLite), le kubelet, containerd, le CNI **Flannel**, CoreDNS, **Traefik** et ServiceLB.
>
> On l'installe en mode **serveur** (control plane) ou **agent** (worker). L'API écoute sur le port **6443**. Dans le projet, `mzouhirS` est le serveur et `mzouhirSW` l'agent ; les deux forment un cluster à deux nœuds.
>
> K3s est certifié : ce qu'on apprend dessus est valable sur n'importe quel Kubernetes.

Points à savoir citer :

- un seul processus `k3s server` regroupe le control plane ;
- containerd, **pas Docker** : `docker ps` ne montre pas les conteneurs Kubernetes ;
- Traefik est l'Ingress Controller par défaut ;
- SQLite par défaut, etcd en option ;
- API : `6443` ; Flannel : `8472/UDP`.

### 1.2 « Explique-moi le fonctionnement de base de Vagrant »

> **Réponse modèle :**
>
> Vagrant décrit des machines virtuelles dans un fichier texte, le **Vagrantfile**. On y déclare la **box** (l'image de base), le **provider** (VirtualBox), le **réseau**, les **ressources** et les **scripts de provisioning**.
>
> `vagrant up` crée et configure les VM de façon **reproductible** ; `vagrant destroy -f` les supprime ; `vagrant ssh` permet d'y entrer. Tout l'environnement est donc décrit par du code, versionné dans Git.

Points à savoir citer :

- `config.vm.box` : image de base ;
- `config.vm.network "private_network", ip: ...` : réseau host-only ;
- `config.vm.provision "shell", path: ...` : script exécuté au premier démarrage ;
- le dossier du projet est monté dans la VM sous `/vagrant` ;
- SSH sans mot de passe via une clé générée par Vagrant.

### 1.3 « Explique-moi le fonctionnement de base de K3d »

> **Réponse modèle :**
>
> K3d exécute **K3s dans des conteneurs Docker**. Au lieu de créer des VM, il crée un cluster Kubernetes **jetable en quelques secondes**. Il expose les ports des nœuds vers l'hôte (par exemple `8888:80`), fusionne le kubeconfig, et s'utilise ensuite comme un cluster K3s normal avec `kubectl`.
>
> C'est plus léger et plus rapide que des VM : pratique pour le développement local et la CI.

Différences à retenir :

| | K3s | K3d |
|---|---|---|
| Les nœuds sont… | des machines / VM | des **conteneurs Docker** |
| Installation | binaire + systemd | binaire `k3d` + Docker |
| Durée de création | minutes | secondes |
| Usage | edge, IoT, lab, prod légère | dev local, CI, clusters jetables |
| Kubeconfig | `/etc/rancher/k3s/k3s.yaml` | fusionné par `k3d` dans `~/.kube/config` |

### 1.4 « Qu'est-ce que la CI, et qu'est-ce qu'Argo CD ? »

> **Réponse modèle :**
>
> L'**intégration continue (CI)** automatise la construction, les tests et la livraison du code à chaque commit. Le but est de détecter les erreurs tôt et de rendre les livraisons reproductibles.
>
> **Argo CD** est un outil **GitOps** : il surveille un dépôt Git qui décrit l'état désiré du cluster, le compare à l'état réel, et **synchronise** les différences. Git est la **source de vérité** : un commit/push déclenche (ou permet) le déploiement. On peut synchroniser automatiquement ou manuellement, voir le diff, et revenir en arrière via Git.
>
> Dans la p3 : le dépôt GitHub contient le `deployment.yaml` de l'application ; Argo CD le déploie dans le namespace `dev`. On change le tag `v1` → `v2` dans Git, on pousse, et Argo CD met le cluster à jour.

---

## 2. Partie 1 — Configuration

### 2.1 Ce que l'évaluateur vérifie

| Point | Attendu dans le projet |
|---|---|
| `Vagrantfile` dans `p1/` | présent, lisible, similaire à l'exemple du sujet |
| Nombre de VM | **2** |
| Distribution | dernière stable du choix du groupe (`bento/ubuntu-24.04`) |
| IP primaire | `.110` pour le serveur, `.111` pour le worker |
| Noms | login + `S` / login + `SW` → `mzouhirS` / `mzouhirSW` |

### 2.2 Ta réponse / ta démo

> « Le `Vagrantfile` déclare deux machines. La première, `mzouhirS`, est le serveur K3s en `192.168.56.110` ; la seconde, `mzouhirSW`, est l'agent en `192.168.56.111`. Les deux utilisent la box `bento/ubuntu-24.04`, 1 vCPU et 1024 Mo, avec le provider VirtualBox et un script de provisioning propre à chaque rôle. »

Montrer :

```bash
cd p1
cat Vagrantfile
```

Puis expliquer les blocs :

- `config.vm.define "mzouhirS"` et `"mzouhirSW"` : deux VM ;
- `first.vm.hostname` / `second.vm.hostname` : les hostnames, qui deviennent les noms des nœuds Kubernetes ;
- `private_network, ip:` : le réseau host-only ;
- `provider "virtualbox"` : mémoire, CPU, nom VirtualBox ;
- `provision "shell", path:` : `server.sh` pour le serveur, `worker.sh` pour l'agent.

### 2.3 Pourquoi ces choix ?

| Choix | Justification |
|---|---|
| **Box Ubuntu 24.04** | distribution stable, supportée, disponible chez `bento` |
| **1 vCPU / 1024 Mo** | ressources minimales demandées par le sujet |
| **Deux cartes réseau** | NAT (`eth0`) pour Internet, host-only (`eth1`) pour le cluster |
| **`node-ip` + `flannel-iface`** | force K3s à utiliser `eth1`, sinon il prend l'IP NAT `10.0.2.15` et les pods ne communiquent pas |
| **Scripts séparés** | lisibilité et séparation des rôles |

> **Point de vigilance :** le sujet demande la **dernière stable**. Ubuntu 24.04 est une LTS stable et supportée ; si l'évaluateur est pointilleux et qu'une version plus récente est disponible, sache justifier ton choix (stabilité, compatibilité de la box) ou adapte la box.

---

## 3. Partie 1 — Usage

### 3.1 Entrer dans les VM

```bash
vagrant ssh mzouhirS
vagrant ssh mzouhirSW
```

> **Ce que ça fait :** Vagrant ouvre une session SSH avec la clé privée qu'il a générée. Aucun mot de passe n'est utilisé.

### 3.2 Vérifier l'interface primaire et l'IP

L'évaluateur peut demander la commande du sujet :

```bash
ip a show $(ip route | grep default | awk '{print $5}')
```

> **Décryptage :**
> - `ip route` liste les routes ;
> - `grep default` garde la route par défaut ;
> - `awk '{print $5}'` extrait le nom de l'interface ;
> - `ip a show <interface>` affiche l'interface et ses adresses.

Sur ces VM, l'interface **primaire** au sens du sujet est celle du réseau host-only (`eth1`) : elle doit porter `192.168.56.110` ou `.111`. La route par défaut, elle, passe par `eth0` (NAT). Si l'évaluateur utilise la commande telle quelle, il verra `eth0` et l'IP NAT : il faut alors expliquer que **le sujet parle de l'interface du réseau du projet**, et montrer `ip a` en entier, puis `ip a show eth1`.

> **Réponse de secours :** « La route par défaut passe par `eth0` (NAT, pour Internet). L'interface dédiée au projet est `eth1`, en host-only, avec l'IP `192.168.56.110`. K3s est forcé dessus via `node-ip` et `flannel-iface`. »

### 3.3 Vérifier les hostnames

```bash
hostname
```

Attendu : `mzouhirS` et `mzouhirSW`.

### 3.4 Vérifier le cluster K3s

Sur le **serveur** :

```bash
kubectl get nodes -o wide
```

Attendu :

| NAME | STATUS | ROLES | INTERNAL-IP |
|---|---|---|---|
| `mzouhirs` | `Ready` | `control-plane` | `192.168.56.110` |
| `mzouhirsw` | `Ready` | `<none>` | `192.168.56.111` |

> **Explication de la sortie :**
> - `NAME` : le hostname du nœud ;
> - `STATUS Ready` : le kubelet du nœud est sain et le nœud peut recevoir des pods ;
> - `ROLES control-plane` : c'est le serveur K3s ; l'agent n'a pas de rôle ;
> - `INTERNAL-IP` : l'adresse annoncée pour le réseau des pods et l'API ; elle est forcée par `node-ip` ;
> - `CONTAINER-RUNTIME containerd` : K3s n'utilise pas Docker.

### 3.5 Questions fréquentes de la partie 1

| Question | Réponse |
|---|---|
| Pourquoi deux cartes réseau ? | NAT pour Internet (télécharger K3s, les images) ; host-only pour le réseau privé du projet |
| Pourquoi forcer `node-ip` ? | Sinon K3s choisit l'IP NAT `10.0.2.15`, et les pods ne communiquent pas entre nœuds |
| Pourquoi `flannel-iface` ? | Flannel doit encapsuler le trafic des pods sur `eth1`, pas sur NAT |
| Où est le token ? | `/var/lib/rancher/k3s/server/node-token` sur le serveur, copié dans `p1/confs/node-token` (ignoré par Git) |
| Pourquoi le worker n'a-t-il pas `kubectl` ? | Il n'a pas de kubeconfig admin ; seul le serveur pilote le cluster |
| Que se passe-t-il si le token est faux ? | L'agent ne rejoint pas le cluster ; `journalctl -u k3s-agent` montre l'erreur |
| Comment prouver la reproductibilité ? | `vagrant destroy -f && vagrant up`, puis vérifier les deux nœuds `Ready` |

---

## 4. Partie 2 — Configuration

### 4.1 Ce que l'évaluateur vérifie

| Point | Attendu |
|---|---|
| `Vagrantfile` dans `p2/` | présent, lisible |
| Nombre de VM | **1** |
| Distribution | dernière stable (`bento/ubuntu-24.04`) |
| IP primaire | `192.168.56.110` |
| Nom | login + `S` → `mzouhirS` |
| Fichiers supplémentaires | vérifiés et expliqués |

### 4.2 Ta réponse / ta démo

> « La p2 utilise une seule VM, `mzouhirS`, en `192.168.56.110`. Le provisioning installe K3s en mode serveur, puis applique les manifests : trois Deployments, trois Services `ClusterIP` et un Ingress. `app2` a 3 réplicas ; `app1` et `app3` en ont 1. L'Ingress route selon l'en-tête `Host` et possède une route par défaut vers `app3`. »

Montrer :

```bash
cd p2
cat Vagrantfile
find . -maxdepth 2 -type f
```

> **Point de vigilance :** le `Vagrantfile` actuel demande **2048 Mo** alors que le sujet conseille 512/1024. Ce n'est pas interdit, mais l'évaluateur peut demander pourquoi. Réponse : « K3s + Traefik + 5 pods ; 1024 Mo suffisent souvent, 2048 sécurise le démarrage. » Si tu veux être aligné, passe à 1024 avant la soutenance. La box est la même que pour la p1 (`bento/ubuntu-24.04`, LTS stable), avec la même remarque sur la « dernière stable ».

---

## 5. Partie 2 — Usage

### 5.1 Vérifier le nœud

```bash
kubectl get nodes -o wide
```

Attendu : un seul nœud, `mzouhirS`, `Ready`, `192.168.56.110`.

### 5.2 Montrer les trois applications

```bash
kubectl get all
```

> **Ce que ça affiche :** les pods, les Services et les Deployments (et les ReplicaSets). **Pas** les Ingress, **pas** les ConfigMaps : ce sont d'autres types d'objets.

Attendu :

- `deployment.apps/app1` → 1 pod ;
- `deployment.apps/app2` → **3 pods** ;
- `deployment.apps/app3` → 1 pod ;
- `service/app1`, `service/app2`, `service/app3` en `ClusterIP`.

> **Explication :** chaque application a un ConfigMap (`index.html`), un Service `ClusterIP` et un Deployment. Le Service ne sert qu'à l'intérieur du cluster ; c'est l'Ingress qui expose les trois applications sur le port 80.

### 5.3 Montrer l'Ingress (l'évaluateur ne donne pas la commande)

C'est à toi de la donner :

```bash
kubectl get ingress
```

```bash
kubectl describe ingress apps-ingress
```

Puis expliquer :

> « L'Ingress `apps-ingress` est de classe `traefik`. Il contient trois règles : `app1.com` → Service `app1`, `app2.com` → Service `app2`, et une règle **sans `host`** qui sert de route par défaut vers `app3`. Traefik lit cet objet et configure son routeur HTTP. »

### 5.4 Tester les trois routes

```bash
curl -H 'Host: app1.com' http://192.168.56.110
curl -H 'Host: app2.com' http://192.168.56.110
curl http://192.168.56.110
```

| Requête | Réponse attendue |
|---|---|
| `Host: app1.com` | `Welcome from APP1` |
| `Host: app2.com` | `Welcome from APP2` |
| sans `Host` (ou autre) | `Welcome from APP3` |

> **Pourquoi `curl` sans `-H` tombe sur app3 :** l'en-tête `Host` vaut `192.168.56.110`, aucune règle `app1.com`/`app2.com` ne correspond, donc Traefik applique la règle sans `host` : la route par défaut.

### 5.5 Questions fréquentes de la partie 2

| Question | Réponse |
|---|---|
| Différence Service / Ingress ? | Le Service est **L4** (IP:port, load balancing) ; l'Ingress est **L7** (HTTP, lit `Host` et le chemin) |
| Pourquoi des Services `ClusterIP` ? | Ils ne doivent pas être exposés directement ; Traefik est la seule entrée sur le port 80 |
| Pourquoi `app2` a 3 réplicas ? | Exigence du sujet ; le Service répartit les requêtes entre les 3 pods |
| Comment l'Ingress trouve-t-il le Service ? | Par le nom et le port indiqués dans `backend.service` ; le Service doit être dans le même namespace |
| Que se passe-t-il si le sélecteur du Service est faux ? | Les endpoints sont vides → `503` via Traefik |
| Pourquoi `kubectl get all` ne montre pas l'Ingress ? | `all` ne regroupe qu'un sous-ensemble de types ; l'Ingress se liste avec `kubectl get ingress` |
| Comment tester depuis un navigateur ? | Ajouter `192.168.56.110 app1.com app2.com` dans `/etc/hosts`, puis ouvrir `http://app1.com` |
| Que signifie un `404` de Traefik ? | Aucune règle ne correspond : Ingress absent, mauvais `ingressClassName`, ou mauvais `Host` |
| Comment vérifier les pods ciblés par un Service ? | `kubectl get endpointslices -l kubernetes.io/service-name=<service>` |

---

## 6. Partie 3 — Configuration

> La partie 3 est maintenant dans le dépôt (`p3/scripts/`, `p3/confs/`). Vérifie le jour de la soutenance que le cluster k3d et Argo CD démarrent.

### 6.1 Ce que l'évaluateur vérifie

| Point | Attendu |
|---|---|
| Fichiers dans `p3/` | présents et expliqués |
| Démarrage | le groupe démarre l'infrastructure (script) |
| Namespaces | au moins `argocd` et `dev` |
| Pod dans `dev` | au moins 1 pod |
| Namespace vs Pod | explication correcte |
| Services | Argo CD et l'application tournent |
| Argo CD | installé, accessible dans le navigateur, login/mot de passe fournis |
| Dépôt GitHub | **public**, avec le **login** d'un membre dans le nom |
| Image Docker | Wil (`wil42/playground`) ou personnelle |
| Docker Hub | si personnelle : login dans le nom du dépôt + tags **`v1`** et **`v2`** |
| Synchronisation | Argo CD déploie l'application depuis GitHub |

### 6.2 Architecture attendue

```
k3d cluster
├── namespace argocd   → Argo CD (UI, contrôleur, repo-server)
└── namespace dev      → application (Playground v1/v2)
        ▲
        │ synchronisation GitOps
        │
GitHub public (login dans le nom)  ←  commit/push  ←  toi
        │
        └── deployment.yaml : image wil42/playground:v1 (puis v2)
```

### 6.3 Le script d'installation

Le sujet demande un **script** qui installe les paquets nécessaires. Il doit au minimum :

1. installer **Docker** (prérequis de K3d) ;
2. installer **kubectl** ;
3. installer **k3d** ;
4. créer le cluster avec le **mapping de port** vers l'application ;
5. éventuellement installer Argo CD.

> **Réponse modèle :** « Le script installe Docker, kubectl et k3d, puis crée le cluster k3d. Le port `8888` est publié vers l'hôte pour joindre l'application. Ensuite, on crée les namespaces `argocd` et `dev`, on installe Argo CD dans `argocd`, et on déclare l'Application qui pointe vers le dépôt GitHub. »

### 6.4 Namespace vs Pod (question explicitement demandée)

> **Réponse modèle :**
>
> Un **Pod** est la plus petite unité déployable : un ou plusieurs conteneurs qui partagent le réseau (`localhost`), les volumes et un cycle de vie. Il tourne sur un nœud.
>
> Un **namespace** est un **cloisonnement logique de l'API** : il regroupe des objets, rend les noms locaux, et sert de support aux quotas et au RBAC. Ce n'est ni un nœud, ni une frontière de sécurité forte.
>
> Dans la p3 : `argocd` contient Argo CD, `dev` contient l'application. Un pod de `dev` ne « devient » pas un namespace : ce sont deux notions différentes.

### 6.5 Dépôt GitHub et image Docker

| Choix | Ce qu'il faut vérifier |
|---|---|
| **Image de Wil** | `wil42/playground:v1` et `:v2`, port `8888` |
| **Image personnelle** | dépôt Docker Hub public avec le **login** dans le nom, tags `v1` et `v2` |
| **Dépôt GitHub** | public, nom contenant le **login** (ex. `mzouhir_config`), avec les manifests de l'application |
| **Application** | un `deployment.yaml` (et Service/Ingress si besoin) lisible par Argo CD |

---

## 7. Partie 3 — Usage

### 7.1 Vérifier les namespaces et le pod

```bash
kubectl get ns
kubectl get pods -n dev
```

Attendu : `argocd` et `dev` en `Active`, et au moins un pod `Running` dans `dev`.

### 7.2 Accéder à Argo CD

Le port-forward classique :

```bash
kubectl port-forward svc/argocd-server -n argocd 8443:443
```

Puis ouvrir `https://localhost:8443` dans le navigateur.

> **Décryptage :** `port-forward` ouvre un tunnel local vers le Service `argocd-server` du namespace `argocd` ; le port local `8443` correspond au port `443` du Service. Ce n'est pas un Ingress : c'est un accès de secours pour l'administration.

Récupérer le mot de passe initial :

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```

> **Décryptage :** le Secret contient le mot de passe en base64 ; `base64 -d` le décode. L'utilisateur est `admin`.

### 7.3 Expliquer Argo CD (ce que l'évaluateur attend)

> « Argo CD compare en boucle l'état décrit dans Git avec l'état réel du cluster. Si les deux diffèrent, l'application est **OutOfSync**. En mode automatique, Argo CD applique les manifests ; sinon, on clique sur **Sync**. L'interface montre l'arbre des objets, le diff, l'état de santé et l'historique. Git reste la source de vérité : pour changer de version, on modifie le dépôt, pas le cluster. »

Vocabulaire à placer :

- **Application** : objet Argo CD qui relie un dépôt Git à un namespace ;
- **Synced / OutOfSync** : état désiré identique ou différent ;
- **Healthy / Degraded** : état de santé des ressources ;
- **Sync policy** : automatique ou manuelle ;
- **Prune** : supprime les ressources retirées de Git ;
- **Self-heal** : corrige une dérive manuelle.

### 7.4 Vérifier la v1

```bash
curl http://localhost:8888/
```

> **Dans notre p3**, le mapping k3d publié est `8888:80` (Traefik). L'accès direct est donc `curl http://localhost:8888/`.

Attendu :

```json
{"status":"ok", "message": "v1"}
```

> **Pourquoi `localhost:8888` :** le port `8888` est publié par k3d depuis le cluster vers l'hôte ; l'application écoute sur `8888`.

### 7.5 Passer de v1 à v2 (la démonstration clé)

1. modifier le fichier dans le dépôt GitHub :

```yaml
image: wil42/playground:v2
```

2. commit + push ;
3. Argo CD détecte le changement (ou on clique sur **Sync**) ;
4. vérifier :

```bash
curl http://localhost:8888/
```

> L'accès direct est `http://localhost:8888/` (mapping k3d `8888:80`).

Attendu :

```json
{"status":"ok", "message": "v2"}
```

> **Explication à donner :** « On ne modifie pas le cluster à la main. On change l'image dans Git, on pousse, et Argo CD synchronise. C'est le principe GitOps : le dépôt décrit l'état voulu, l'outil le rend réel. »

### 7.6 Questions fréquentes de la partie 3

| Question | Réponse |
|---|---|
| Différence K3s / K3d ? | K3s = nœuds sur machines/VM ; K3d = nœuds dans des conteneurs Docker |
| Pourquoi Docker pour K3d ? | K3d crée des conteneurs qui jouent le rôle de nœuds |
| Pourquoi `argocd` et `dev` séparés ? | séparation des responsabilités : l'outil de déploiement et l'application |
| Comment Argo CD sait quoi déployer ? | via l'objet `Application` : `repoURL`, `path`, `destination.namespace` |
| Que se passe-t-il si je change le cluster à la main ? | Argo CD le voit comme une dérive ; `selfHeal` la corrige, sinon il faut synchroniser |
| Comment revenir en arrière ? | `git revert` (ou revenir à un commit précédent) puis sync ; Argo CD garde aussi un historique |
| Pourquoi le dépôt doit être public ? | Argo CD doit pouvoir le cloner sans identifiants |
| Pourquoi le login dans le nom du dépôt ? | exigence du sujet pour identifier le groupe |
| Pourquoi deux tags `v1`/`v2` ? | pour démontrer le changement de version sans reconstruire l'image |
| Où est le mot de passe Argo CD ? | Secret `argocd-initial-admin-secret` dans `argocd` |

---

## 8. Bonus — GitLab (uniquement si le mandatory est parfait)

> **Implémentation actuelle** : GitLab est déployé dans le namespace `gitlab` par des **manifests YAML** (`bonus/confs/gitlab/` : ConfigMap, PVC, Deployment, Service, Ingress), sans Helm. Il est exposé sur `http://gitlab.localhost:8888`. Le dépôt local est `root/lmilando-iot-conf`, et l'Application Argo CD utilise l'URL interne `http://gitlab.gitlab.svc.cluster.local/root/lmilando-iot-conf.git`. Les scripts `20`→`29` automatisent tout : ajout du host, installation, mot de passe, jeton, création du projet, push, vérification et changement de version (`29_deploy_version.sh v1|v2`).

### 8.1 Ce que l'évaluateur vérifie

| Point | Attendu |
|---|---|
| Dossier `bonus/` | fichiers de configuration présents et expliqués |
| GitLab | fonctionne, accessible |
| Création de dépôt | on crée un dépôt et on y ajoute du code devant l'évaluateur |
| GitOps avec GitLab | Argo CD utilise un dépôt **local GitLab**, pas GitHub |
| v1/v2 | le changement de version fonctionne toujours |

### 8.2 Réponse modèle

> « GitLab est déployé localement dans le cluster, dans le namespace `gitlab`, avec des manifests YAML : un ConfigMap de configuration Omnibus, deux PVC, un Deployment, un Service et un Ingress Traefik sur `gitlab.localhost`. Le mot de passe root est généré et stocké dans un Secret. On crée un dépôt GitLab public `root/lmilando-iot-conf`, on y pousse les manifests de l'application, et l'Application Argo CD pointe vers l'URL interne du Service GitLab (`http://gitlab.gitlab.svc.cluster.local/root/lmilando-iot-conf.git`). On refait le cycle v1 → v2 : commit, push, synchronisation, vérification avec `29_deploy_version.sh`. »

### 8.3 Points à savoir

- GitLab est **lourd** : ~2.5 Gi de requests, 6 Gi de limite, PVC 1 Gi + 20 Gi ; premier démarrage long (10–20 min).
- GitLab est exposé sur `http://gitlab.localhost:8888` (entrée `/etc/hosts` ajoutée par `20_add_gitlab_host.sh`).
- Argo CD joint GitLab par le **DNS interne** (`gitlab.gitlab.svc.cluster.local`), pas par `localhost`.
- Le dépôt GitLab est public : Argo CD le clone sans credentials.
- Le mot de passe root est lu via `23_show_gitlab_password.sh` ; le jeton est dans `~/.gitlab-lab-token` (`600`).
- Le changement de version se fait par `29_deploy_version.sh v2` (ou commit/push manuel dans `~/gitlab-repos/lmilando-iot-conf`).
- Le bonus n'est évalué que si **tout** le mandatory est parfait.

---

## 9. Banque de questions pièges

| Question | Réponse courte |
|---|---|
| Pod vs conteneur ? | Le pod est l'unité Kubernetes ; il contient un ou plusieurs conteneurs qui partagent réseau et volumes |
| Deployment vs ReplicaSet vs Pod ? | Deployment gère un ReplicaSet, qui maintient N pods |
| Pourquoi un pod seul n'est-il pas réparé ? | Personne ne maintient son nombre ; le ReplicaSet/Deployment le fait |
| Que fait `kubectl apply` ? | Crée ou met à jour l'état désiré, de façon idempotente |
| Que fait `kubectl create` ? | Crée ; échoue si l'objet existe déjà |
| Différence `port` / `targetPort` / `nodePort` ? | port du Service / port du conteneur / port sur chaque nœud |
| Pourquoi ClusterIP est-il invisible depuis l'extérieur ? | IP virtuelle interne au cluster |
| Pourquoi NodePort est-il visible depuis l'extérieur ? | un port est ouvert sur chaque nœud |
| Que fait un Ingress Controller ? | il lit les objets Ingress et configure le routage HTTP |
| Que se passe-t-il sans Ingress Controller ? | l'Ingress ne fait rien ; Traefik est fourni par K3s |
| Pourquoi `kubectl get all` ne montre pas tout ? | `all` ne regroupe qu'un sous-ensemble de types |
| Pourquoi les Secrets ne sont-ils pas commités ? | base64 n'est pas du chiffrement ; ils seraient lisibles |
| Pourquoi `imagePullPolicy` compte-t-il ? | avec un tag figé, le nœud peut garder l'ancienne image en cache |
| Comment prouver la reproductibilité ? | `vagrant destroy -f && vagrant up` |
| Pourquoi deux nœuds en p1 et un seul en p2 ? | p1 = cluster serveur + agent ; p2 = un seul nœud K3s serveur |
| Pourquoi `eth1` et pas `eth0` ? | `eth1` est le réseau host-only du projet ; `eth0` est le NAT |
| Que se passe-t-il si le worker démarre avant le serveur ? | il n'a pas le token/API ; l'agent échoue puis réessaie |
| Comment diagnostiquer un nœud qui ne rejoint pas ? | `systemctl status k3s-agent`, `journalctl -u k3s-agent -e`, vérifier URL/token/hostname |
| Comment diagnostiquer un pod qui ne démarre pas ? | `kubectl describe pod`, `kubectl logs`, Events |
| Comment diagnostiquer un Service qui ne répond pas ? | `kubectl get endpointslices`, vérifier le sélecteur et les labels |
| Comment diagnostiquer un `404` d'Ingress ? | `kubectl get ingress`, `describe`, `Host`, `ingressClassName`, backend |
| Comment diagnostiquer un `503` ? | Service sans endpoints, mauvais `targetPort`, pods non `Ready` |
| Que fait Argo CD si Git change ? | il détecte le diff et synchronise (auto) ou attend un Sync (manuel) |
| Que fait `prune` ? | supprime les ressources qui ne sont plus dans Git |
| Que fait `selfHeal` ? | annule une modification manuelle du cluster |
| Comment rollback avec Argo CD ? | revenir à un commit précédent dans Git, puis sync |
| Pourquoi un dépôt public ? | Argo CD doit le cloner sans credentials |
| Pourquoi le login dans le nom du dépôt ? | exigence d'identification du sujet |
| Quelle est la différence entre CI et CD ? | CI = intégration/tests ; CD = livraison/déploiement continu |
| Pourquoi K3s utilise containerd et pas Docker ? | runtime léger intégré ; Docker n'est pas nécessaire |
| Où sont les données de K3s ? | SQLite par défaut dans `/var/lib/rancher/k3s` |
| Où est le kubeconfig ? | `/etc/rancher/k3s/k3s.yaml` (root), copié dans `~/.kube/config` |
| Pourquoi `KUBECONFIG` ? | indiquer à `kubectl` quel fichier utiliser |
| Pourquoi le token est-il un secret ? | il permet à un agent de rejoindre le cluster |

---

## 10. Checklist avant la soutenance

### Dépôt

- [ ] `p1/`, `p2/`, `p3/` existent à la racine (et `bonus/` si bonus).
- [ ] Le dépôt est **cloné** sur la machine de soutenance, dans un dossier vide.
- [ ] Aucun secret versionné : `node-token`, `private_key`, kubeconfig.
- [ ] `.gitignore` couvre `.vagrant`, les tokens, les logs.
- [ ] Le README décrit l'état réel du projet.

### Partie 1

- [ ] `vagrant destroy -f && vagrant up` fonctionne.
- [ ] `kubectl get nodes -o wide` → 2 nœuds `Ready`, IP `.110`/`.111`.
- [ ] SSH sans mot de passe sur les deux VM.
- [ ] Hostnames corrects.

### Partie 2

- [ ] `vagrant destroy -f && vagrant up` fonctionne.
- [ ] `kubectl get nodes -o wide` → 1 nœud `Ready`, `.110`.
- [ ] `kubectl get all` → 3 applications, `app2` en 3 réplicas.
- [ ] `kubectl get ingress` → `apps-ingress`.
- [ ] Les 3 `curl -H` renvoient APP1 / APP2 / APP3.

### Partie 3

- [ ] Script d'installation (Docker, kubectl, k3d) fonctionne.
- [ ] `kubectl get ns` → `argocd`, `dev`.
- [ ] `kubectl get pods -n dev` → au moins 1 pod.
- [ ] Argo CD accessible, login/mot de passe prêts.
- [ ] Dépôt GitHub public avec login dans le nom.
- [ ] Image Docker avec tags `v1` et `v2`.
- [ ] `curl localhost:8888` → `v1`.
- [ ] Modification Git → sync → `v2`.

### Bonus

- [ ] GitLab fonctionne.
- [ ] Dépôt GitLab local utilisé par Argo CD.
- [ ] v1 → v2 fonctionne avec GitLab.

---

## 11. Démo express (ordre conseillé)

1. **Préliminaires** : montrer l'arborescence, les trois dossiers, le README.
2. **Explications** : K3s, Vagrant, K3d, CI/Argo CD (2–3 phrases chacun).
3. **p1** : `cat Vagrantfile`, `vagrant ssh`, `hostname`, `ip a`, `kubectl get nodes -o wide`.
4. **p2** : `cat Vagrantfile`, `kubectl get nodes`, `kubectl get all`, `kubectl get ingress`, les 3 `curl -H`.
5. **p3** : `kubectl get ns`, `kubectl get pods -n dev`, Argo CD UI, `curl localhost:8888`, modification Git, sync, `curl` v2.
6. **Bonus** : GitLab, dépôt local, v1/v2.

> Astuce : garde un terminal sur la VM et un onglet sur Argo CD. Pour les `curl`, prépare les trois commandes à l'avance. Pour la p3, prépare le commit `v1` → `v2` mais ne le pousse qu'au moment de la démo.

---

## 12. Ce qu'il faut retenir en une page

- **p1** : deux VM, K3s serveur + agent, IP `.110`/`.111`, `kubectl get nodes` = 2 `Ready`.
- **p2** : une VM, 3 apps, `app2` ×3, Services `ClusterIP`, Ingress `Host` + route par défaut app3.
- **p3** : k3d, namespaces `argocd`/`dev`, Argo CD, GitHub public, image Docker `v1`/`v2`, GitOps.
- **bonus** : GitLab local, Argo CD pointe dessus, v1/v2.
- **Fil rouge** : tout est déclaratif, versionné dans Git, reproductible.
