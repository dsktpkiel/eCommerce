# eCommerce

## WIP: Additional Features

- Kubernetes deployment
- Ansible-based deployment of database changes

React/Vite storefront with an Express API and MongoDB. This repository keeps the local, OCI, and Azure deployment paths separate.

## Deployment status

| Area | Repository support | Live deployment status |
| --- | --- | --- |
| Local Docker Compose | Implemented: builds the frontend and API and runs a local MongoDB container with a persistent volume. | Depends on the developer's Docker setup. |
| OCI VM | Implemented: Compose file pulls GHCR images and connects to an external MongoDB service. CI publishes multi-platform images, including ARM64. | VM, network rules, and the MongoDB service are configured manually; this repository does not provision OCI. |
| Azure App Service | Implemented: Terraform configuration and an OIDC-based GitHub Actions deployment workflow. | Azure resources and identity setup are manual; a successful workflow does not by itself verify the live app. |
| Kubernetes | Work in progress. | No Kubernetes deployment manifests or managed cluster are included. |
| Ansible database changes | Work in progress. | No Ansible automation is included. |

## Local Docker Compose

1. Copy `.env.example` to `.env` and replace the example values with a strong JWT secret and MongoDB root password. Keep the local MongoDB username and password alphanumeric because they are used in a URI.
2. To use MongoDB Atlas instead of the local MongoDB container, set `MONGO_URI` to the Atlas driver connection string and select the `ecommerce` database in its path. URL-encode reserved characters in the database password and allow the connecting IP in Atlas. Leave `MONGO_URI` blank to use the local container.
3. From the repository root, start the stack:

   ```sh
   docker compose up --build
   ```

4. Open `http://localhost:8080`. The API is available at `http://localhost:5000`; the frontend proxies `/api` requests to it. Local MongoDB data persists in the `mongo-data` volume.

Stop the stack with `docker compose down`. To delete the local database volume too, use `docker compose down --volumes`.

## OCI VM deployment

The OCI Compose configuration is `deploy/oci/docker-compose.yml`. It pulls the backend and frontend from GHCR and expects MongoDB to be hosted separately (for example, MongoDB Atlas). It does not start a MongoDB container. The default image tag is `latest`; set `IMAGE_TAG` to a published branch or `sha-<commit>` tag when you want to deploy a specific build. GitHub Actions builds both images for `linux/amd64` and `linux/arm64`, including the architecture used by OCI Ampere A1.

On an OCI Linux VM with Docker Compose installed:

1. Create `deploy/oci/.env` on the VM with the following values. Do not commit it:

   ```dotenv
   MONGO_URI=mongodb+srv://<user>:<url-encoded-password>@<cluster>/ecommerce
   JWT_SECRET=<long-random-secret>
   HTTP_PORT=80
   IMAGE_TAG=latest
   ```

2. Allow the VM's outbound address in the MongoDB provider's network access list. Configure the OCI VCN security list or network security group to allow inbound TCP on the chosen `HTTP_PORT`.
3. From a checkout containing the Compose file, pull and start the images:

   ```sh
   docker compose --env-file deploy/oci/.env -f deploy/oci/docker-compose.yml pull
   docker compose --env-file deploy/oci/.env -f deploy/oci/docker-compose.yml up -d
   ```

4. Check `docker compose --env-file deploy/oci/.env -f deploy/oci/docker-compose.yml ps` and the container logs. The app is reachable at `http://<vm-public-ip>` when `HTTP_PORT` is 80.

At review time, both `latest` image manifests were readable without registry credentials. If package visibility changes, authenticate Docker on the VM with a GitHub token that has read-only package access; do not put that token in this repository or the Compose file. A live OCI VM deployment has not been tested.

## Azure App Service deployment

Azure uses the Terraform configuration in `terraformazure/` to create a Linux App Service plan, API and frontend apps, managed identities, and ACR pull permissions. It uses an existing ACR and external MongoDB. The frontend Nginx container proxies `/api` to the API app over HTTPS, keeping browser API requests same-origin.

The GitHub Actions workflow `.github/workflows/deploy-azure.yml` runs after a successful `CI` workflow on `main`, or when manually dispatched from `main`. It uses GitHub OIDC to sign in to Azure, builds and pushes both images to ACR with `latest` and commit-specific tags, then restarts both App Services so they pull `latest`. It does not use a client secret or other long-lived Azure credential.

### One-time Azure setup

1. Install Terraform 1.5+, Azure CLI, and Docker. Sign in using `az login`, select the subscription with `az account set --subscription <subscription-id>`, and set `ARM_SUBSCRIPTION_ID` for Terraform.
2. Create an ACR. Enable managed-identity authentication for image pulls with `az acr config authentication-as-arm update --name <acr-name> --status enabled`.
3. Create an Azure identity for GitHub Actions and add a federated credential trusting this repository's `main` branch (`repo:dsktpkiel/eCommerce:ref:refs/heads/main`). Grant that identity `AcrPush` on the ACR and permission to restart the two web apps (for example, `Website Contributor` scoped to the apps or their resource group). This identity is separate from the App Service managed identities, which Terraform grants `AcrPull`.
4. The identity running Terraform needs permission to create the resource group contents and create the ACR role assignments (including `Microsoft.Authorization/roleAssignments/write` at the ACR scope).
5. In `terraformazure/`, copy `terraform.tfvars.example` to `terraform.tfvars`. Set a globally unique app name prefix, existing ACR name and resource group, and MongoDB/JWT settings. The tfvars file and Terraform state are ignored by Git. Store state securely because it contains application settings.
6. Provision the Azure resources:

   ```sh
   cd terraformazure
   terraform init
   terraform plan
   terraform apply
   ```

   Terraform outputs the frontend/API URLs and the API app's outbound IP addresses. Allow those addresses in the MongoDB provider's network access list. Terraform can create the apps before images exist; the deployment workflow publishes images and restarts the apps afterward.

### GitHub Actions configuration

Set these repository Actions **secrets** to the OIDC identity metadata (these are identifiers, not client passwords):

- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`

Set these repository Actions **variables**:

- `ACR_NAME`: registry name without `.azurecr.io`.
- `AZURE_RESOURCE_GROUP`: resource group created by Terraform.
- `AZURE_API_APP_NAME`: `<app_name_prefix>-api`.
- `AZURE_WEB_APP_NAME`: `<app_name_prefix>-web`.

After Terraform and the OIDC/role setup are complete, push an application or workflow change to `main` to run CI and deploy, or manually run **Deploy to Azure** from the `main` branch. The app service plan defaults to `B1`, which is a paid Azure tier; review current Azure pricing and your subscription before applying Terraform. This workflow and infrastructure have not been tested against a live Azure subscription in this repository.

## Other Terraform configuration

`terraform/` is a separate local Docker-provider example that builds and runs the two app containers. It is not the OCI or Azure infrastructure configuration and does not provision a production database.

## Configuration and credential note

The backend requires `MONGO_URI` and `JWT_SECRET`. Local Compose reads them from `.env`; OCI Compose reads them from `deploy/oci/.env`; Azure Terraform sets them as App Service settings from the ignored tfvars file. A MongoDB credential was previously committed in repository history. Rotate it before deployment and use the replacement only in secret configuration. Deleting a secret from the current files does not remove it from Git history.
