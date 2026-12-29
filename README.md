
# AccuKnox DevOps Trainee Assessment

## Author

Rama Krishna Nallaganchu

## Project Overview

This repository contains my practical implementation of the AccuKnox DevOps Trainee Assessment.

The project demonstrates Docker containerization, Kubernetes orchestration, CI/CD automation, TLS security, Linux system monitoring, and application health monitoring.

## Repository Links

- GitHub: https://github.com/ramakrishnanallaganchuram-hash/AccuKnox-DevOps-Trainee-Assessment
- Docker Hub: https://hub.docker.com/r/nramakrishna/wisecow
- Original application: https://github.com/nyrahul/wisecow

## Technologies Used

- Ubuntu 24.04 (WSL2)
- Docker
- Docker Hub
- Kubernetes
- Minikube
- Git and GitHub
- GitHub Actions
- Bash Scripting
- Cron
- NGINX Ingress Controller
- OpenSSL
- curl
- Python 3 (GitHub API response parsing)

## Problem 1: Wisecow Application

### Objectives

- Containerize the Wisecow application.
- Publish Docker images to Docker Hub.
- Deploy the application using Kubernetes.
- Automate image building, testing, and publishing.
- Implement automated continuous deployment.
- Configure HTTPS using TLS.

## Architecture

### CI/CD Architecture

```mermaid
flowchart TD
    A[Developer] --> B[GitHub Repository]
    B --> C[GitHub Actions]
    C --> D[Build Docker Image]
    D --> E[Test Application]
    E --> F[Push to Docker Hub]
    C --> G[GitHub Actions API]
    H[Cron Every 5 Minutes] --> I[Bash CD Script]
    G --> I
    F --> I
    I --> J[Kubernetes Rolling Update]
    J --> K[Wisecow Deployment]
```

### Application Architecture

```mermaid
flowchart TD
    A[Client] -->|HTTPS 443| B[NGINX Ingress]
    S[TLS Secret] --> B
    B -->|HTTP 80| C[ClusterIP Service]
    C -->|4499| D[Wisecow Pod 1]
    C -->|4499| E[Wisecow Pod 2]
    F[Application Health Checker] -->|HTTPS| B
    G[System Health Monitor] --> H[WSL Linux Resources]
```

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       └── ci-cd.yaml
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   └── ingress.yaml
├── scripts/
│   ├── continuous-deployment.sh
│   ├── system-health-monitor.sh
│   └── application-health-checker.sh
├── .dockerignore
├── .gitignore
├── Dockerfile
├── LICENSE
├── README.md
└── wisecow.sh
```

## Prerequisites

Install the following tools before running the project:

- Docker
- Git
- kubectl
- Minikube
- Bash
- Python 3
- OpenSSL
- curl
- Cron
- flock

## 1. Clone the Repository

```bash
git clone https://github.com/ramakrishnanallaganchuram-hash/AccuKnox-DevOps-Trainee-Assessment.git

cd AccuKnox-DevOps-Trainee-Assessment
```

## 2. Docker Containerization

The Dockerfile uses Ubuntu 24.04 as its base image.

Application dependencies:

- Bash
- fortune-mod
- fortunes-min
- cowsay
- netcat-openbsd

The application listens on port 4499.

### Build the Docker Image

```bash
docker build -t wisecow:v1 .
```

### Run the Container

```bash
docker run -d \
  --name wisecow-test \
  -p 127.0.0.1:4499:4499 \
  wisecow:v1
```

### Verify the Application

```bash
curl -i http://127.0.0.1:4499
```

Expected result: HTTP 200 and Wisecow ASCII art.

### Remove the Test Container

```bash
docker rm -f wisecow-test
```

## 3. Kubernetes Deployment

Start Minikube:

```bash
minikube start --driver=docker
```

Create the namespace, Deployment, and Service:

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
```

Verify the resources:

```bash
kubectl get deployments -n accuknox
kubectl get pods -n accuknox
kubectl get services -n accuknox
```

### Kubernetes Configuration

| Component | Configuration |
|---|---|
| Namespace | accuknox |
| Deployment | wisecow-deployment |
| Replicas | 2 |
| Service | wisecow-service |
| Service type | ClusterIP |
| Service port | 80 |
| Container port | 4499 |

Kubernetes self-healing was verified by deleting a Pod and observing its automatic replacement.

## 4. Continuous Integration

GitHub Actions automatically runs when changes are pushed to the main branch.

Workflow stages:

1. Checkout source code.
2. Build the Docker image.
3. Run the test container.
4. Verify application connectivity.
5. Remove the test container.
6. Authenticate with Docker Hub.
7. Push the Docker images.

Docker images are published with:

- Git commit SHA tag
- latest tag

### GitHub Actions Secrets

Configure the following repository secrets:

- DOCKERHUB_USERNAME
- DOCKERHUB_TOKEN

Actual credentials must never be committed to the repository.

The workflow also supports manual execution.

## 5. Continuous Deployment

The Bash deployment script retrieves the latest successful push-triggered CI build using the GitHub Actions API.

It verifies the corresponding Docker image and compares it with the current Kubernetes Deployment image.

When a new image is available, the script updates the Deployment and verifies rollout completion.

### Manual Execution

```bash
chmod +x scripts/continuous-deployment.sh

./scripts/continuous-deployment.sh
```

### Automated Execution Using Cron

Open the user crontab:

```bash
crontab -e
```

Example Cron configuration for my local environment:

```cron
*/5 * * * * /usr/bin/flock -n /home/rama_krishna/.wisecow-cd.lock /usr/bin/env PATH=/usr/local/bin:/usr/bin:/bin KUBECONFIG=/home/rama_krishna/.kube/config /bin/bash /home/rama_krishna/AccuKnox-DevOps-Trainee-Assessment/scripts/continuous-deployment.sh >> /home/rama_krishna/AccuKnox-DevOps-Trainee-Assessment/scripts/cd.log 2>&1
```

Adjust the paths for your own environment.

The Cron job checks for successful CI builds every five minutes. flock prevents overlapping executions.

### Verification

```bash
crontab -l
tail -n 30 scripts/cd.log
kubectl rollout status deployment/wisecow-deployment -n accuknox
```

Automatic deployment of a new commit-tagged image was successfully verified.

## 6. TLS and HTTPS Configuration

Enable the Minikube Ingress addon:

```bash
minikube addons enable ingress
```

Create a secure directory outside the repository:

```bash
mkdir -p ~/wisecow-tls
chmod 700 ~/wisecow-tls
```

Generate a self-signed TLS certificate:

```bash
openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout ~/wisecow-tls/tls.key \
  -out ~/wisecow-tls/tls.crt \
  -subj "/CN=wisecow.local" \
  -addext "subjectAltName=DNS:wisecow.local"
```

Protect the private key:

```bash
chmod 600 ~/wisecow-tls/tls.key
```

Create the Kubernetes TLS Secret:

```bash
kubectl create secret tls wisecow-tls \
  --cert="$HOME/wisecow-tls/tls.crt" \
  --key="$HOME/wisecow-tls/tls.key" \
  -n accuknox
```

Apply the Ingress manifest:

```bash
kubectl apply -f k8s/ingress.yaml
```

Verify the Ingress:

```bash
kubectl get ingress -n accuknox
```

### HTTPS Verification

```bash
curl -i --max-time 15 \
  --cacert "$HOME/wisecow-tls/tls.crt" \
  --resolve "wisecow.local:443:$(minikube ip)" \
  https://wisecow.local/
```

Verified result: HTTP/2 200.

### HTTP to HTTPS Redirection

```bash
curl -i --max-time 15 \
  --resolve "wisecow.local:80:$(minikube ip)" \
  http://wisecow.local/
```

Verified result: HTTP/1.1 308 Permanent Redirect.

The temporary NodePort Service used during testing was removed after successful HTTPS configuration.

Private keys are stored outside the public repository.

## Problem 2: Bash Scripting

Two scripting tasks were implemented and tested.

## Task 1: System Health Monitoring

Script:

`scripts/system-health-monitor.sh`

### Features

- CPU utilization monitoring.
- Memory utilization monitoring.
- Root filesystem utilization monitoring.
- System process count monitoring.
- Configurable resource thresholds.
- Console alerts and timestamped log reports.

### Default Thresholds

| Resource | Threshold |
|---|---|
| CPU | 80% |
| Memory | 80% |
| Disk | 80% |
| Process count | 500 |

### Execute the Script

```bash
./scripts/system-health-monitor.sh
```

### Normal Test Results

| Resource | Observed Value | Status |
|---|---|---|
| CPU | 3% | OK |
| Memory | 22% | OK |
| Disk | 2% | OK |
| Process count | 119 | OK |

### Simulated Alert Testing

```bash
CPU_THRESHOLD=0 \
MEMORY_THRESHOLD=1 \
DISK_THRESHOLD=1 \
PROCESS_THRESHOLD=1 \
./scripts/system-health-monitor.sh
```

All four resource alerts were successfully generated without overloading the system.

### Log Verification

```bash
cat scripts/system-health.log

grep -n '\[ALERT\]' scripts/system-health.log
```

## Task 2: Application Health Checker

Script:

`scripts/application-health-checker.sh`

### Features

- HTTPS connectivity checking.
- TLS certificate verification.
- HTTP status code detection.
- Response time measurement.
- UP and DOWN status reporting.
- Timestamped log reports.
- Success and failure exit codes.

### UP Testing

```bash
./scripts/application-health-checker.sh

echo "Exit code: $?"
```

Verified results:

- HTTP status: 200
- Application status: UP
- Response time: 0.098041 seconds
- Exit code: 0

### Simulated DOWN Testing

```bash
APP_IP=127.0.0.1 TIMEOUT=5 \
./scripts/application-health-checker.sh

echo "Exit code: $?"
```

Verified results:

- Connection failure detected.
- Application status: DOWN
- Exit code: 1

The actual Kubernetes application was not stopped during this test.

### Log Verification

```bash
cat scripts/application-health.log
```

Both UP and DOWN reports were successfully recorded.

## Testing Summary

| Test | Result |
|---|---|
| Docker image build | Passed |
| Container connectivity | Passed |
| Docker Hub image publishing | Passed |
| Kubernetes Deployment | Passed |
| Kubernetes Service | Passed |
| Kubernetes self-healing | Passed |
| GitHub Actions CI | Passed |
| Automated CD | Passed |
| HTTPS connectivity | Passed |
| TLS certificate validation | Passed |
| HTTP to HTTPS redirection | Passed |
| System resource monitoring | Passed |
| Threshold alert generation | Passed |
| System monitoring logs | Passed |
| Application UP detection | Passed |
| Simulated DOWN detection | Passed |
| Application health logs | Passed |

## Security Practices

- Docker Hub credentials are managed using GitHub Actions Secrets.
- TLS private keys are stored outside the repository.
- Runtime log files are excluded using .gitignore.
- HTTPS requests use certificate verification.
- The application uses a ClusterIP Service.
- The temporary application NodePort Service was removed.
- Docker image deployments use commit-specific tags.

## Limitations and Future Improvements

- This implementation runs in a local WSL2 and Minikube environment.
- Continuous deployment requires WSL, Docker, Minikube, and Cron to remain operational.
- The CD script updates the application image but does not automatically reconcile changes to all Kubernetes manifests.
- The CD script does not implement automatic rollback.
- The GitHub API is subject to unauthenticated rate limits.
- TLS uses a self-signed certificate for local testing.
- TLS terminates at the Ingress; internal backend traffic uses HTTP.
- NGINX Ingress is used for this local demonstration; a maintained controller should be selected for new production deployments.
- System monitoring measures WSL Linux resources and the root filesystem, not the complete Windows host.
- Monitoring scripts perform individual checks when executed.
- Application health checking does not calculate historical uptime percentages.
- Application health checking is configured for the local Wisecow endpoint.
- If Minikube IP discovery fails, the health checker may exit before producing a report.
- Future improvements include scheduled monitoring, readiness probes, automatic rollback, improved error handling, and centralized monitoring.

## Conclusion

This assessment demonstrates practical knowledge of Docker, Kubernetes, CI/CD automation, Linux administration, TLS security, Bash scripting, monitoring, and troubleshooting.

The Wisecow application was successfully containerized, deployed, automatically updated, and accessed through HTTPS. Both selected monitoring scripts were implemented and tested.

## License and Attribution

The original Wisecow application was developed by its upstream contributors.

Original repository:
https://github.com/nyrahul/wisecow

The original Apache 2.0 license is retained in this repository.
