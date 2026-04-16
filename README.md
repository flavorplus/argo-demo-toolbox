# Octopus ArgoCD Demo Toolbox

An isolated, single-command demo environment that runs ArgoCD on a local KinD cluster and connects it to your Octopus Deploy instance via the Argo Gateway. Nothing is installed on your machine beyond Docker Desktop.

## Quick Start

```bash
docker run -it --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v argo-demo-kubeconfig:/root/.kube \
  -p 30443:30443 \
  ghcr.io/<your-org>/argo-demo-toolbox:latest
```

> Replace `<your-org>` with your GitHub org/user after the pipeline has built the image.

The container automatically:
- Creates a KinD cluster (`octopus-argo-demo`)
- Fixes networking between the toolbox and KinD
- Verifies cluster connectivity
- Shows ArgoCD credentials if already installed

Then run:

```bash
setup-demo.sh
```

This installs ArgoCD and prints the JWT token you need for Octopus.

## Connecting to Octopus

1. Open your Octopus demo instance
2. Go to **Infrastructure → Argo CD Instances → Add**
3. Fill in:
   - **Name:** `demo-argocd`
   - **API URL:** `argocd-server.argocd.svc.cluster.local`
   - **Web URL:** `https://localhost:30443`
   - **JWT Token:** paste the token from `setup-demo.sh`
4. Copy the Helm command Octopus generates
5. Run it in the toolbox, appending: `--set gateway.argocd.insecure="true"`

## ArgoCD UI

Once set up, access it on your host machine at:

```
https://localhost:30443
```

Username: `admin` — password is shown in the terminal.

## Cleanup

Inside the container:

```bash
teardown.sh
```

Then on your host:

```bash
docker volume rm argo-demo-kubeconfig
```

## Building Locally

If you don't want to use the pre-built image:

```bash
git clone <this-repo>
cd <this-repo>
docker build -t argo-demo-toolbox .
```

Then use `argo-demo-toolbox` instead of the `ghcr.io/...` image in the run command.
