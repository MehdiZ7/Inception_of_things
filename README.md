# Inception of Things (IoT)

> Projet d'administration système (42) : découvrir Kubernetes à travers **K3s**, **Vagrant**, **K3d** et **Argo CD**.
>
> Ce README est le document unique du projet. Il sera complété au fur et à mesure de l'avancement (p1, p2, p3, bonus).

---

## Sommaire

- [Présentation](#présentation)
- [Structure du dépôt](#structure-du-dépôt)
- [Prérequis](#prérequis)
- [Partie 1 — K3s & Vagrant](#partie-1--k3s--vagrant)
- [Partie 2 — K3s & trois applications](#partie-2--k3s--trois-applications)
- [Partie 3 — K3d & Argo CD](#partie-3--k3d--argo-cd)
- [Bonus — GitLab](#bonus--gitlab)
- [Sécurité](#sécurité)

---

## Présentation

Le projet consiste à construire, par étapes, une infrastructure Kubernetes reproductible :

1. **p1** : deux machines virtuelles créées par **Vagrant**, formant un cluster **K3s** serveur + agent.
2. **p2** : trois applications web exposées via un **Ingress** (routage HTTP par nom d'hôte) sur un cluster K3s.
3. **p3** : un cluster **K3d** (K3s dans Docker) et un déploiement **GitOps** avec **Argo CD** depuis un dépôt GitHub public.
4. **bonus** : une instance **GitLab** locale intégrée au cluster.

Le fil rouge : **tout est décrit par du code** (Vagrantfile, scripts, manifests YAML), versionné dans Git et reproductible.

---

## Structure du dépôt

```
.
├── README.md
├── p1/
│   ├── Vagrantfile
│   ├── confs/
│   │   ├── server.yaml
│   │   ├── worker.yaml
│   │   └── node-token        # généré, ignoré par Git
│   └── scripts/
│       ├── server.sh
│       └── worker.sh
├── p2/
│   ├── Vagrantfile
│   ├── confs/
│   │   └── server.yaml
│   ├── scripts/
│   │   ├── server.sh
│   │   └── deploy.sh
│   └── manifest/
│       ├── app1.yaml
│       ├── app2.yaml
│       ├── app3.yaml
│       └── ingress.yaml
├── p3/
│   ├── confs/                  # copie du dépôt de configuration GitHub
│   │   ├── README.md
│   │   ├── argocd/
│   │   │   └── applications/
│   │   │       └── playground.yaml
│   │   └── manifests/
│   │       └── playground/
│   │           ├── deployment.yaml
│   │           ├── service.yaml
│   │           └── ingress.yaml
│   └── scripts/
│       ├── 00_install_docker.sh
│       ├── 01_install_kubectl.sh
│       ├── 02_install_k3d.sh
│       ├── 04_install_helm.sh
│       ├── 05_create_dev_cluster.sh
│       ├── 10_kubectl_check.sh
│       ├── 11_install_argo_cd.sh
│       ├── 12_launch_argo_cd.sh
│       ├── 13_show_password.sh
│       ├── 14_open_tunnel.sh
│       ├── 15_test_tunnel.sh
│       ├── 16_install_argocd_cli.sh
│       └── 17_argocd_cli_test.sh
├── bonus/
│   ├── confs/
│   │   ├── README.md
│   │   ├── gitlab/
│   │   │   ├── gitlab-config.yaml
│   │   │   ├── gitlab-deployment.yaml
│   │   │   ├── gitlab-ingress.yaml
│   │   │   ├── gitlab-pvc.yaml
│   │   │   └── gitlab-service.yaml
│   │   └── repo/               # contenu du dépôt GitLab local
│   │       ├── argocd/applications/playground.yaml
│   │       └── manifests/playground/{deployment,service,ingress}.yaml
│   └── scripts/                # base 00→17 + GitLab 20→29
└── cours/                      # notes de cours (hors rendu)
```

Les dossiers `p1`, `p2` et `p3` (et `bonus`) sont à la **racine** du dépôt, comme demandé par le sujet. Chacun contient ses fichiers de configuration (`confs/`) et ses scripts (`scripts/`).

---

## Prérequis

- **Vagrant** (testé avec 2.4.9)
- **VirtualBox** (testé avec 7.2.x), utilisateur membre du groupe `vboxusers`
- Une box Ubuntu : `bento/ubuntu-24.04`
- De l'espace disque pour la box et les disques de VM (idéalement un espace scratch type `/goinfre`)

Pour la **p3** (sur la machine de soutenance, sans Vagrant) :

- **Docker** (prérequis de K3d)
- **kubectl**, **k3d**, **Helm** (installés par les scripts `p3/scripts/`)
- accès Internet : GitHub (dépôt public), Docker Hub (`wil42/playground`), releases Argo CD

Pour le **bonus** (GitLab local) :

- prévoir de la mémoire : GitLab demande ~2.5 Gi (limite 6 Gi) et 21 Gi de disques (PVC) ;
- `jq` et `openssl` (installés/utilisés par les scripts `bonus/scripts/`).

Remarque : la p1 et la p2 ne nécessitent **pas** `sudo`. Selon la machine, le stockage global de Vagrant (`VAGRANT_HOME`) doit pointer vers un disque suffisamment grand, car les box peuvent être volumineuses.

---

## Partie 1 — K3s & Vagrant

### Objectif

Mettre en place un cluster Kubernetes léger composé de deux machines virtuelles, entièrement décrites et provisionnées par Vagrant :

- `mzouhirS` : nœud **serveur** K3s (control plane) — `192.168.56.110`
- `mzouhirSW` : nœud **agent** K3s (worker) — `192.168.56.111`

Le cluster doit être **reproductible** : `vagrant destroy -f && vagrant up` doit recréer un environnement fonctionnel sans intervention manuelle.

### Architecture

```
        Hôte (ton poste)
        ├── VirtualBox
        ├── vboxnet0 : 192.168.56.1/24
        │
        ├── VM mzouhirS   : 192.168.56.110   → k3s server (control plane)
        └── VM mzouhirSW  : 192.168.56.111   → k3s agent  (worker)
                     │
        réseau host-only 192.168.56.0/24
```

Chaque VM a deux cartes : **NAT** (`eth0`, accès Internet) et **host-only** (`eth1`, réseau du projet). K3s est forcé à utiliser `eth1` pour son IP de nœud et pour Flannel.

### Structure de `p1/`

```
p1/
├── Vagrantfile
├── confs/
│   ├── server.yaml       # config K3s du serveur (node-ip, flannel-iface)
│   ├── worker.yaml       # config K3s de l'agent (node-ip, server, token-file)
│   └── node-token        # généré au provisioning, ignoré par Git
└── scripts/
    ├── server.sh         # installation + configuration du serveur
    └── worker.sh         # installation + configuration de l'agent
```

Le fichier `confs/node-token` est un **secret** : généré au premier `vagrant up` et exclu du dépôt via `.gitignore`. Le dossier `.vagrant/` est également ignoré.

### Fonctionnement

**Vagrantfile**

- Deux machines déclarées avec `config.vm.define`.
- Hostnames `mzouhirS` / `mzouhirSW`, noms VirtualBox identiques et **uniques**.
- Réseau **host-only** avec IP fixes `.110` / `.111`.
- Ressources minimales : **1 vCPU** et **1024 Mo** de RAM par VM.
- Un script de provisioning par machine, le serveur étant déclaré **avant** le worker.

**Script serveur (`scripts/server.sh`)**

1. Installe les prérequis (`curl`).
2. Copie `confs/server.yaml` vers `/etc/rancher/k3s/config.yaml` (force `node-ip` et `flannel-iface`).
3. Installe K3s en mode **serveur**.
4. Rend `kubectl` utilisable par l'utilisateur `vagrant` :
   - copie du kubeconfig dans `/home/vagrant/.kube/config`,
   - permissions `600`,
   - export idempotent de `KUBECONFIG` dans `~/.bashrc`.
5. Publie le **token** dans `confs/node-token` (dossier synchronisé `/vagrant`) avec des droits restrictifs.
6. Redémarre K3s pour garantir la prise en compte de la configuration.

**Script worker (`scripts/worker.sh`)**

1. Installe les prérequis (`curl`).
2. Copie `confs/worker.yaml` vers `/etc/rancher/k3s/config.yaml` (force `node-ip`, `flannel-iface`, `server`, `token-file`).
3. Copie le token dans un fichier root-only (`/etc/rancher/k3s/agent-token`).
4. Installe K3s en mode **agent** sans blocage systemd, puis démarre le service.
5. Le worker rejoint automatiquement le cluster.

### Répartition des secrets

| Secret | Emplacement | Droits | Versionné ? |
|---|---|---|---|
| Token de jonction | `p1/confs/node-token` | `600` | **non** (`.gitignore`) |
| Kubeconfig admin | `/etc/rancher/k3s/k3s.yaml` (VM) | `600` root | non (dans la VM) |
| Kubeconfig utilisateur | `/home/vagrant/.kube/config` (VM) | `600` | non (dans la VM) |
| `.vagrant/` (état local) | projet | — | **non** (`.gitignore`) |

### Utilisation

```bash
cd p1
vagrant up            # crée, démarre et provisionne les deux VM
vagrant status
vagrant ssh mzouhirS
vagrant ssh mzouhirSW
```

Pour repartir de zéro :

```bash
vagrant destroy -f
vagrant up
```

**SSH sans mot de passe**

L'authentification se fait par **clé SSH** (pas de mot de passe) :

```bash
# méthode 1 : via Vagrant
vagrant ssh mzouhirS
vagrant ssh mzouhirSW

# méthode 2 : avec la clé générée par Vagrant
ssh -i .vagrant/machines/mzouhirS/virtualbox/private_key vagrant@192.168.56.110
ssh -i .vagrant/machines/mzouhirSW/virtualbox/private_key vagrant@192.168.56.111
```

`vagrant ssh-config <nom>` affiche l'utilisateur, le port et le chemin de la clé effectivement utilisés. Pour que la commande littérale `ssh vagrant@192.168.56.110` fonctionne sans `-i`, il faut configurer la clé côté poste (entrée `~/.ssh/config` ou `ssh-add`) ; ce n'est pas géré par le projet.

**kubectl**

Depuis le **serveur** (le worker ne pilote pas le cluster) :

```bash
vagrant ssh mzouhirS
kubectl get nodes -o wide
kubectl get pods -A
```

Le shell de `vagrant` exporte `KUBECONFIG` et utilise le kubeconfig copié dans `~/.kube/config`.

### Vérifications

```bash
# deux nœuds Ready, bonnes IP internes
kubectl get nodes -o wide

# pods système
kubectl get pods -n kube-system
```

Résultat attendu :

| Nœud | Statut | INTERNAL-IP | Rôle |
|---|---|---|---|
| `mzouhirs` | `Ready` | `192.168.56.110` | control-plane |
| `mzouhirsw` | `Ready` | `192.168.56.111` | \<none\> |

On doit également voir dans `kube-system` : `coredns`, `traefik`, `svclb-traefik` (un pod par nœud), `local-path-provisioner`, `metrics-server`.

### Dépannage de la p1

| Symptôme | Cause probable / piste |
|---|---|
| `vagrant up` bloqué à « Waiting for machine to boot / SSH address » | VM figée au boot. Vérifier la console (`VBoxManage controlvm <vm> screenshotpng`). Un écran bloqué sur `clk: Disabling unused clocks` pointe vers la paravirtualisation KVM ; forcer `--paravirtprovider none` peut débloquer. |
| `k3s-agent` reste en `activating` | Unité `Type=notify` avec attente infinie. Les scripts démarrent l'agent avec `INSTALL_K3S_SKIP_START=true` puis `systemctl start --no-block`. |
| Un seul nœud visible | `systemctl status k3s-agent` et `journalctl -u k3s-agent -e` : token, URL, hostname, port 6443. |
| `INTERNAL-IP = 10.0.2.15` | `node-ip` / `flannel-iface` absents ou faux. Corriger la config puis redémarrer K3s. |
| `Node password rejected` / duplicate hostname | Deux VM avec le même hostname, ou ancien `/etc/rancher/node/password`. Utiliser des hostnames uniques ; supprimer l'ancien nœud si nécessaire. |
| `Connection refused` sur `https://192.168.56.110:6443` | API non joignable : serveur arrêté, mauvaise IP/port, pare-feu. |
| `ssh vagrant@IP` demande un mot de passe | Utiliser `vagrant ssh` ou `ssh -i <clé>` ; voir la section SSH. |
| `/vagrant` vide dans la VM | Guest Additions absentes ou `vboxfs` en échec. |
| VM perdues après changement de poste | Les disques sont sur un espace scratch (`/goinfre`) non portable. Le code, lui, est dans Git : recréer avec `vagrant up`. |

---

## Partie 2 — K3s & trois applications

### Objectif

Un seul nœud K3s (`mzouhirS`, `192.168.56.110`) expose **trois applications web** sur le port 80, routées par nom d'hôte :

- `app1.com` → `app1` (1 réplica) ;
- `app2.com` → `app2` (3 réplicas) ;
- tout autre `Host` → `app3` (route par défaut).

Le routage HTTP (couche 7) est assuré par l'**Ingress** de **Traefik**, installé par défaut avec K3s. Les trois Services restent des `ClusterIP` : ils ne sont pas exposés directement.

### Architecture

```
        client (curl / navigateur)
          │  Host: app1.com | app2.com | autre
          ▼
   192.168.56.110:80  →  Traefik (Ingress Controller K3s)
          ├── app1.com  →  Service app1  →  Deployment app1  (1 pod)
          ├── app2.com  →  Service app2  →  Deployment app2  (3 pods)
          └── défaut    →  Service app3  →  Deployment app3  (1 pod)
```

### Structure de `p2/`

```
p2/
├── Vagrantfile
├── confs/
│   └── server.yaml          # node-ip + flannel-iface
├── scripts/
│   ├── server.sh            # installation de K3s serveur + kubeconfig
│   └── deploy.sh            # attente de l'API, apply des manifests, attente des rollouts
└── manifest/
    ├── app1.yaml            # ConfigMap + Service + Deployment app1
    ├── app2.yaml            # idem, avec replicas: 3
    ├── app3.yaml            # idem app3
    └── ingress.yaml         # règles Host + route par défaut
```

### Fonctionnement

**Vagrantfile**

- une seule VM `mzouhirS`, hostname `mzouhirS`, IP host-only `192.168.56.110` ;
- 1 vCPU, **2048 Mo** de RAM (K3s + Traefik + 5 pods) ;
- provisioning en deux temps : `server.sh` puis `deploy.sh`.

**Script serveur (`scripts/server.sh`)**

1. installe `curl` ;
2. copie `confs/server.yaml` dans `/etc/rancher/k3s/config.yaml` (`node-ip`, `flannel-iface`) ;
3. installe K3s en mode **serveur** ;
4. copie le kubeconfig dans `~vagrant/.kube/config` et exporte `KUBECONFIG` ;
5. redémarre K3s pour appliquer la configuration.

**Script de déploiement (`scripts/deploy.sh`)**

1. attend que l'API réponde ;
2. attend que le nœud soit `Ready` ;
3. applique tous les manifests de `manifest/` ;
4. attend la fin des rollouts des trois Deployments ;
5. attend que l'Ingress reçoive son adresse ;
6. affiche l'état final (`deploy`, `svc`, `ingress`).

**Manifests**

- chaque application a son **ConfigMap** (`index.html`), son **Service `ClusterIP`** et son **Deployment** ;
- `app2` a `replicas: 3`, `app1` et `app3` ont `replicas: 1` ;
- `ingress.yaml` définit deux règles `Host` (`app1.com`, `app2.com`) et une règle **sans `Host`** qui sert de route par défaut vers `app3`.

### Utilisation

```bash
cd p2
vagrant up
```

Pour tout reconstruire :

```bash
vagrant destroy -f
vagrant up
```

### Vérifications

Depuis la VM ou depuis l'hôte :

```bash
# état des objets
vagrant ssh mzouhirS -c 'kubectl get deploy,svc,ingress'

# les trois routes
curl -H 'Host: app1.com' http://192.168.56.110
curl -H 'Host: app2.com' http://192.168.56.110
curl http://192.168.56.110
```

Résultat attendu :

| Requête | Réponse |
|---|---|
| `Host: app1.com` | `Welcome from APP1` |
| `Host: app2.com` | `Welcome from APP2` |
| sans `Host` (ou autre) | `Welcome from APP3` |
| `kubectl get deploy app2` | `READY 3/3` |
| `kubectl get ingress` | `apps-ingress` avec l'adresse `192.168.56.110` |

Depuis un navigateur, ajouter les entrées dans `/etc/hosts` de ton poste :

```
192.168.56.110  app1.com
192.168.56.110  app2.com
```

### Dépannage de la p2

| Symptôme | Cause probable / piste |
|---|---|
| `404` sur `http://192.168.56.110/` | aucune règle par défaut, ou Ingress non appliqué (`kubectl get ingress`) |
| `503` sur un `Host` | Service backend absent, ou sans endpoints (`kubectl get endpointslices`) |
| `app1.com` renvoie `404` | faute de frappe dans l'en-tête `Host`, ou règle absente |
| `app2.com` ne répond pas | `app2` n'a pas ses 3 réplicas prêtes, ou le Service ne cible pas les pods |
| Ingress sans adresse | Traefik n'est pas prêt : `kubectl get pods -n kube-system` |
| `404` de Traefik malgré l'Ingress | `ingressClassName: traefik` manquant ou faux |
| Erreur au `vagrant up` sur `deploy.sh` | API pas encore prête ; relancer `vagrant provision` |

---

## Partie 3 — K3d & Argo CD

### Objectif

Déployer de façon **GitOps** l'application `playground` (`wil42/playground`, port `8888`) dans un cluster **K3d** :

- cluster K3d `dev-cluster` (1 serveur, 2 agents) ;
- namespaces **`argocd`** (Argo CD) et **`dev`** (application) ;
- dépôt GitHub **public** contenant les manifests : [`roxanmlr/lmilando-iot-conf`](https://github.com/roxanmlr/lmilando-iot-conf) ;
- **Argo CD** synchronise le dépôt vers le namespace `dev` ;
- image Docker Hub `wil42/playground`, tags **`v1`** et **`v2`**.

### Architecture

```
GitHub public : roxanmlr/lmilando-iot-conf
├── argocd/applications/playground.yaml    # Application Argo CD
└── manifests/playground/
    ├── deployment.yaml                    # image wil42/playground:v1
    ├── service.yaml                       # ClusterIP, port 8888
    └── ingress.yaml                       # Traefik, route /
             │
             │  Argo CD lit le dépôt et synchronise (toutes les ~45 s)
             ▼
k3d cluster dev-cluster
├── namespace argocd   → Argo CD (UI, controller, repo-server)
└── namespace dev      → Deployment wil-playground, Service, Ingress
                              │
                mapping k3d 8888 → 80 (Traefik)
                              ▼
                  http://localhost:8888/
```

### Structure de `p3/`

- **`p3/scripts/`** : scripts numérotés d'installation et de vérification ;
- **`p3/confs/`** : copie des fichiers du dépôt de configuration GitHub (`argocd/applications/`, `manifests/playground/`).

Le dépôt de configuration est la **source de vérité**. Il contient des manifests YAML bruts (pas de Helm) : Argo CD lit le dossier `manifests/playground`.

### Scripts

| Script | Rôle |
|---|---|
| `00_install_docker.sh` | installe Docker (prérequis de K3d) |
| `01_install_kubectl.sh` | installe `kubectl` |
| `02_install_k3d.sh` | installe `k3d` |
| `04_install_helm.sh` | installe Helm via snap (outil annexe) |
| `05_create_dev_cluster.sh` | crée le cluster `dev-cluster` (1 serveur, 2 agents, API 6550, mapping `8888:80`) |
| `10_kubectl_check.sh` | vérifie le contexte, les nœuds, les namespaces et `kube-system` |
| `11_install_argo_cd.sh` | crée le namespace `argocd`, règle la réconciliation à 45 s et installe Argo CD |
| `12_launch_argo_cd.sh` | attend que les pods Argo CD soient prêts |
| `13_show_password.sh` | affiche le mot de passe admin initial |
| `14_open_tunnel.sh` | ouvre un `port-forward` `8443` → `443` vers `argocd-server` |
| `15_test_tunnel.sh` | teste l'accès HTTPS à Argo CD |
| `16_install_argocd_cli.sh` | installe le CLI `argocd` et se connecte |
| `17_argocd_cli_test.sh` | vérifie la connexion CLI (`app list`, etc.) |

### Utilisation

1. lancer les scripts d'installation dans l'ordre : `00`, `01`, `02`, `04`, `05` ;
2. vérifier le cluster : `10` ;
3. installer et lancer Argo CD : `11`, `12`, puis `13` (mot de passe), `14` (tunnel), `15` (test) ;
4. déclarer l'Application Argo CD :

```bash
kubectl apply -n argocd -f confs/argocd/applications/playground.yaml
```

L'Application pointe vers le dépôt GitHub, chemin `manifests/playground`, namespace `dev`, avec synchronisation automatique (`prune` + `selfHeal`).

### Accès

- **Argo CD** : `https://localhost:8443` après `14_open_tunnel.sh` (utilisateur `admin`, mot de passe donné par `13_show_password.sh`).
- **Application** : le mapping k3d expose `8888` sur l'hôte → Traefik (80) → Ingress → Service `playground` (8888) → pod.

```bash
curl http://localhost:8888/
# {"status":"ok", "message": "v1"}
```

> L'accès direct correspond à l'exemple du sujet (`curl http://localhost:8888/`). Si le port `8888` est déjà pris sur ta machine, change le mapping dans `05_create_dev_cluster.sh`.

### Passer de `v1` à `v2`

1. dans le dépôt GitHub, modifier `manifests/playground/deployment.yaml` :

```yaml
image: wil42/playground:v2
```

2. `git commit` + `git push` ;
3. Argo CD détecte le changement (réconciliation toutes les ~45 s) et synchronise automatiquement ;
4. vérifier :

```bash
curl http://localhost:8888/
# {"status":"ok", "message": "v2"}
```

En cas de besoin, forcer la synchronisation depuis l'interface Argo CD ou avec `argocd app sync playground`.

### Dépannage de la p3

| Symptôme | Piste |
|---|---|
| `k3d` absent | relancer `02_install_k3d.sh` ; Docker doit tourner |
| cluster absent | `k3d cluster list` puis `05_create_dev_cluster.sh` |
| pods Argo CD pas `Ready` | `kubectl get pods -n argocd`, vérifier les ressources |
| Application `OutOfSync` | vérifier le dépôt GitHub, le chemin `manifests/playground`, puis synchroniser |
| pod dans `dev` absent | vérifier `destination.namespace: dev` dans l'Application |
| `404` sur `localhost:8888` | Ingress non appliqué ou mauvais port ; `kubectl get ingress -n dev` |
| `curl localhost:8888` échoue | vérifier le mapping `8888:80` (`05_create_dev_cluster.sh`) et que le port n'est pas déjà utilisé sur l'hôte |
| changement Git non pris en compte | attendre ~45 s ou cliquer sur Sync ; vérifier `git push` |
| `ImagePullBackOff` | vérifier `wil42/playground:v1` sur Docker Hub |

### Sécurité de la p3

- le dépôt GitHub est **public** (Argo CD doit le cloner sans identifiants) : il ne contient que des manifests, aucun secret ;
- le mot de passe Argo CD est lu depuis le Secret `argocd-initial-admin-secret`, jamais stocké dans le dépôt ;
- le kubeconfig k3d reste dans `~/.kube/config` sur la machine de soutenance.

---

## Bonus — GitLab

### Objectif

Héberger le dépôt GitOps dans un **GitLab local** déployé dans le cluster, et prouver que le cycle Argo CD `v1` → `v2` fonctionne toujours avec ce dépôt.

- GitLab est déployé dans le namespace **`gitlab`** (manifests YAML, sans Helm) ;
- il est exposé par Traefik sur `http://gitlab.localhost:8888` ;
- le dépôt GitOps local est `http://gitlab.localhost:8888/root/lmilando-iot-conf.git` ;
- Argo CD lit ce dépôt par l'adresse **interne** au cluster : `http://gitlab.gitlab.svc.cluster.local/root/lmilando-iot-conf.git`.

### Architecture

```
k3d cluster dev-cluster (1 serveur, 2 agents)
├── namespace argocd   → Argo CD (lit le dépôt GitLab via le DNS interne)
├── namespace gitlab   → GitLab CE + PVC (config 1 Gi, data 20 Gi)
│                        Service gitlab:80, Ingress gitlab.localhost
└── namespace dev      → application playground (v1/v2)

hôte
├── http://localhost:8888/         → Traefik → Ingress → playground (app)
└── http://gitlab.localhost:8888   → Traefik → Ingress → GitLab
```

### Structure de `bonus/`

- **`bonus/confs/gitlab/`** : manifests GitLab (ConfigMap `gitlab-omnibus-config`, PVC, Deployment, Service, Ingress) ;
- **`bonus/confs/repo/`** : contenu du dépôt GitLab local (`argocd/applications/playground.yaml`, `manifests/playground/`) ;
- **`bonus/scripts/`** : `00`→`17` = base commune (Docker, kubectl, k3d, jq, cluster, Argo CD), `20`→`29` = GitLab et démonstration GitOps.

### Scripts GitLab (`20` → `29`)

| Script | Rôle |
|---|---|
| `20_add_gitlab_host.sh` | ajoute `127.0.0.1 gitlab.localhost` dans `/etc/hosts` |
| `21_install_gitlab.sh` | crée le namespace `gitlab`, génère le mot de passe root (Secret `gitlab-root-password`) et applique `confs/gitlab/` |
| `22_wait_gitlab.sh` | attend que GitLab soit prêt (premier démarrage long) et teste `/-/readiness` |
| `23_show_gitlab_password.sh` | affiche le mot de passe root de GitLab |
| `24_create_gitlab_token.sh` | crée un jeton personnel (API + write_repository), stocké dans `~/.gitlab-lab-token` (`600`) |
| `25_create_gitlab_project.sh` | crée le projet public `root/lmilando-iot-conf` et vérifie la lecture anonyme |
| `26_push_repo_to_gitlab.sh` | pousse `confs/repo/` dans le dépôt GitLab local |
| `27_check_gitlab_from_argocd.sh` | vérifie que le pod `argocd-repo-server` joint le dépôt GitLab interne |
| `28_bootstrap_app.sh` | applique l'Application Argo CD, attend `Synced/Healthy`, puis `curl http://localhost:8888/` |
| `29_deploy_version.sh v1\|v2` | modifie l'image dans le dépôt GitLab, commit + push, mesure la synchro et vérifie la réponse |

### Utilisation

1. base : `00`, `01`, `02`, `03` (jq), `05`, `10`, `11`, `12`, `13`, `14`, `15`, `16`, `17` ;
2. GitLab : `20`, `21`, `22`, `23` (mot de passe), puis `24`, `25`, `26` ;
3. vérifier la liaison Argo CD → GitLab : `27` ;
4. déployer l'application : `28` ;
5. changer de version : `29_deploy_version.sh v2` (puis `v1` pour revenir).

### Accès

- **GitLab** : `http://gitlab.localhost:8888` — utilisateur `root`, mot de passe via `23_show_gitlab_password.sh` ;
- **Application** : `http://localhost:8888/` → `{"status":"ok","message":"v1"}` puis `v2` ;
- **Argo CD** : `https://localhost:8443` (tunnel `14_open_tunnel.sh`).

### Ce que le bonus démontre à l'évaluateur

- créer un dépôt dans GitLab et y ajouter du code : le dépôt `lmilando-iot-conf` et le push de `confs/repo/` ;
- Argo CD utilise bien le dépôt **GitLab local** (repoURL interne), pas GitHub ;
- le changement `v1` → `v2` par commit/push dans GitLab fonctionne toujours.

### Sécurité et ressources

- mot de passe root GitLab **généré aléatoirement** (Secret Kubernetes), jamais dans le dépôt ;
- jeton GitLab stocké uniquement dans `~/.gitlab-lab-token` (`600`) ;
- GitLab consomme beaucoup de ressources : `requests: 2.5 Gi`, `limit: 6 Gi`, PVC 1 Gi + 20 Gi ; le premier démarrage peut prendre 10 à 20 minutes ;
- le bonus n'est évalué que si **tout** le mandatory est parfait.

---

## Sécurité

- Le token de jonction est stocké en `600` et **jamais** versionné.
- Le kubeconfig contient des certificats **admin** : il reste sur le serveur, avec des permissions restrictives.
- `.vagrant/` contient l'UUID des VM et des clés privées locales : il n'est pas versionné.
- Aucun mot de passe n'est utilisé pour SSH : uniquement des clés.
- Ne jamais ajouter un token au dépôt, même temporairement.
- Le mot de passe admin d'Argo CD est lu depuis le Secret `argocd-initial-admin-secret` : il n'est jamais écrit dans un fichier versionné.
- Le dépôt GitHub de configuration de la p3 est public : il ne contient que des manifests, aucun secret.
- Le mot de passe root de GitLab (bonus) est généré aléatoirement et stocké dans le Secret `gitlab-root-password` ; il n'est jamais versionné.
- Le jeton d'accès GitLab (bonus) est stocké uniquement dans `~/.gitlab-lab-token` (`600`), pas dans le dépôt.

---

## Suite

Ce dépôt sera complété au fur et à mesure :

- [x] p1 — Vagrant + K3s (serveur + agent)
- [x] p2 — trois applications + Ingress
- [x] p3 — K3d + Argo CD
- [x] bonus — GitLab
