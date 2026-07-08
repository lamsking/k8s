# Kubernetes WordPress Deployment (Raw Manifests, No Helm)

A WordPress + MySQL deployment on Kubernetes built entirely from hand-written YAML manifests — no Helm — to demonstrate a solid understanding of core Kubernetes objects (Deployments, Services, volumes, and env-based service discovery) rather than relying on a packaged chart.

## Stack
- Kubernetes
- MySQL
- WordPress
- YAML manifests (Deployments, Services, Volumes)

## Architecture

```
[ User ] --> NodePort Service --> [ WordPress Deployment (pod) ]
                                          |
                                   ClusterIP Service
                                          |
                                  [ MySQL Deployment (1 replica) ]
                                          |
                                  hostPath volume (/data on node)
```

- **MySQL** runs as a single-replica Deployment, exposed internally only via a **ClusterIP** service — never reachable from outside the cluster.
- **WordPress** connects to MySQL using environment variables pointing at the ClusterIP service name (Kubernetes DNS), and is exposed externally via a **NodePort** service.
- WordPress data is persisted to a volume mounted at `/data` on the node, so content survives pod restarts.

## What it does
- Deploys MySQL as a single-replica Deployment
- Creates a ClusterIP Service to expose MySQL only inside the cluster
- Deploys WordPress with the environment variables needed to connect to the MySQL service (host, database, user, password)
- Mounts a volume at `/data` on the node so WordPress content/media persists across pod restarts
- Exposes the WordPress frontend externally via a NodePort Service

## How to run

```bash
# Clone the repo
git clone https://github.com/lamsking/k8s-cluster-deployment
cd k8s-cluster-deployment

# Apply manifests in order
kubectl apply -f mysql-deployment.yaml
kubectl apply -f mysql-service.yaml
kubectl apply -f wordpress-deployment.yaml
kubectl apply -f wordpress-service.yaml

# Check everything is running
kubectl get pods
kubectl get svc
```

Once the NodePort service is up, find the exposed port and node IP:

```bash
kubectl get svc wordpress-service
# Access via http://<node-ip>:<node-port>
```


## What I'd improve next
- Replace the hostPath volume with a proper PersistentVolume/PersistentVolumeClaim for portability across nodes
- Move MySQL credentials into a Kubernetes Secret instead of plain environment variables
- Add resource requests/limits on both Deployments
- Add a readiness/liveness probe on the WordPress deployment
- Package this as a Helm chart as a follow-up, to compare the abstraction against the hand-written version
