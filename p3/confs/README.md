*This project has been created as part of 42 curriculum by lmilando and mzouhir*

# Description
Configuration repository of a local kubernetes (k3d) piloted by Argo CD.

This repo is the **source of truth**:  the state of the cluster must corresponds to its content.
It contains declaratives configurations (Helm Chart, Argo CD's Application ),not docker images.
The images are in Docker Hub: [`wil42/playground`](https://hub.docker.com/r/wil42/playground) (tags `v1` et `v2`).

## Structure
```text
.
├── confs
│   ├── argocd
│   │   └── applications
│   │       └── playground.yaml
│   ├── manifests
│   │   └── playground
│   │       ├── deployment.yaml
│   │       ├── ingress.yaml
│   │       └── service.yaml
│   └── README.md
└── scripts
    ├── 00_install_docker.sh
    ├── 01_install_kubectl.sh
    ├── 02_install_k3d.sh
    ├── 05_create_dev_cluster.sh
    ├── 10_kubectl_check.sh
    ├── 11_install_argo_cd.sh
    ├── 12_launch_argo_cd.sh
    ├── 13_show_password.sh
    ├── 14_open_tunnel.sh
    ├── 15_test_tunnel.sh
    ├── 16_install_argocd_cli.sh
    └── 17_argocd_cli_test.sh
```
1. Argo CD read this repo
1. then it read the plain manifests in manifests/playground
1. It compares desired state with cluster state, every ~45 s
1. If it's different, then it synchronizes


# Instructions

## Config repo
Put all files in conf/ directory in a github repo
The choosen repo for our project is https://github.com/roxanmlr/lmilando-iot-conf

## Init
Launch all scripts in the scripts/ directory

## Bootstrap
```bash
sudo kubectl apply -n argocd -f argocd/applications/playground.yaml
```

## Check pods
```bash
 sudo kubectl -n dev get pods
 sudo kubectl -n dev exec -it deploy/wil-playground -- sh
```
## Deploy a new version

Modify `manifests/playground/deployment.yaml`
```yaml
image: wil42/playground:v2
```

then :
```bash
git add manifests/playground/deployment.yaml
git commit -m "Deploy playground v2"
git push origin main
```

No commands `kubectl apply`, `helm upgrade` or `argocd app sync` are necessary.

## Rewinding
```bash
sudo kubectl -n argocd get application playground
sudo kubectl -n dev get deploy wil-playground -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
curl http://localhost:8888/
```

## Cleaning
```bash
sudo k3d cluster delete dev-cluster
```
