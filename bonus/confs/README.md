*This project has been created as part of 42 curriculum by lmilando and mzouhir*

# Description
GitOps configuration repository of a local Kubernetes cluster (k3d) piloted by Argo CD.
It is hosted on a **local GitLab** running in the same cluster (namespace `gitlab`).

This repo is the **source of truth**: the state of the `dev` namespace must correspond to its content.
It contains plain Kubernetes manifests and the Argo CD Application, not Docker images.
The images are on Docker Hub: [`wil42/playground`](https://hub.docker.com/r/wil42/playground) (tags `v1` and `v2`).

## Structure
```text
.
├── confs
│   ├── gitlab
│   │   ├── gitlab-config.yaml
│   │   ├── gitlab-deployment.yaml
│   │   ├── gitlab-ingress.yaml
│   │   ├── gitlab-pvc.yaml
│   │   └── gitlab-service.yaml
│   ├── README.md
│   └── repo
│       ├── argocd
│       │   └── applications
│       │       └── playground.yaml
│       └── manifests
│           └── playground
│               ├── deployment.yaml
│               ├── ingress.yaml
│               └── service.yaml
└── scripts
    ├── 00_install_docker.sh
    ├── 01_install_kubectl.sh
    ├── 02_install_k3d.sh
    ├── 03_install_jq.sh
    ├── 05_create_dev_cluster.sh
    ├── 10_kubectl_check.sh
    ├── 11_install_argo_cd.sh
    ├── 12_launch_argo_cd.sh
    ├── 13_show_password.sh
    ├── 14_open_tunnel.sh
    ├── 15_test_tunnel.sh
    ├── 16_install_argocd_cli.sh
    ├── 17_argocd_cli_test.sh
    ├── 20_add_gitlab_host.sh
    ├── 21_install_gitlab.sh
    ├── 22_wait_gitlab.sh
    ├── 23_show_gitlab_password.sh
    ├── 24_create_gitlab_token.sh
    ├── 25_create_gitlab_project.sh
    ├── 26_push_repo_to_gitlab.sh
    ├── 27_check_gitlab_from_argocd.sh
    ├── 28_bootstrap_app.sh
    └── 29_deploy_version.sh
```

## Repository URLs
| the local gitlab repo | `http://gitlab.localhost:8888/root/lmilando-iot-conf.git` |
| Argo CD               | `http://gitlab.gitlab.svc.cluster.local/root/lmilando-iot-conf.git` |

## How it works
1. Argo CD reads this public repo (branch `main`, path `manifests/playground`) without credentials.
2. It compares the manifests with the cluster state every 45 s (polling).
3. If they differ, it synchronizes automatically (`automated`, `prune`, `selfHeal`).

## Bootstrap (once)
```bash
sudo kubectl apply -n argocd -f argocd/applications/playground.yaml
```

## Deploy a new version
In `manifests/playground/deployment.yaml`, replace `image: wil42/playground:v1` with `image: wil42/playground:v2`, then:
```bash
git commit -am "Deploy playground v2"
git push origin main
```
No `kubectl apply` or `argocd app sync` command is needed.

## Roll back
Put `v1` back (or `git revert HEAD`), commit and push.

## Check
```bash
sudo kubectl -n argocd get application playground
sudo kubectl -n dev get deploy wil-playground -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
curl http://localhost:8888/   # {"status":"ok", "message": "v1"}
```
