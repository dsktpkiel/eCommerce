# eCommerce

## WIP: Additional Features

- Kubernetes deployment
- Ansible-based deployment of database changes
- Web app and API deployment

React/Vite storefront with an Express API and MongoDB. Docker Compose is the simplest local run path. The Azure deployment uses Linux App Service containers, an existing Azure Container Registry (ACR), and MongoDB Atlas or another reachable MongoDB service.

## Run locally with Docker Compose

1. Copy `.env.example` to `.env` and replace both example secrets with long random values. Keep the Mongo username and password alphanumeric because Compose uses them in a MongoDB URI.
2. To use MongoDB Atlas instead of the local MongoDB container, set `MONGO_URI` in `.env` to the Atlas driver connection string and select the `ecommerce` database in its path. URL-encode reserved characters in the database password. Leave `MONGO_URI` blank to use the local MongoDB container. Atlas must allow the client IP in its project IP access list.
3. Start the stack from the repository root:

   ```sh
   docker compose up --build
   ```

4. Open `http://localhost:8080`. The API is available at `http://localhost:5000`; the frontend proxies `/api` requests to it. MongoDB data persists in the `mongo-data` volume when using the local container.

Stop with `docker compose down`. To remove the local database volume too, use `docker compose down --volumes`.

## Azure deployment

The Terraform configuration in `terraformazure/` creates a Linux App Service plan, an API app, a frontend app, managed identities, and ACR pull permissions. It expects an ACR and MongoDB connection string to exist already. The frontend Nginx container proxies `/api` to the API app over HTTPS, so browser requests remain same-origin.

### One-time infrastructure setup

1. Install Terraform 1.5+, Azure CLI, and Docker. Sign in with `az login`, select the subscription with `az account set --subscription <subscription-id>`, and set `ARM_SUBSCRIPTION_ID` to that subscription ID.
2. Create an ACR in Azure. Enable managed-identity authentication for image pulls with `az acr config authentication-as-arm update --name <acr-name> --status enabled`. Give the Terraform identity permission to manage the resource group, Web Apps, and role assignments.
3. In `terraformazure/`, copy `terraform.tfvars.example` to `terraform.tfvars`. Set the globally unique app name prefix, existing ACR details, and secrets. The tfvars file and Terraform state are ignored by Git; store state securely because it contains application settings.
4. Provision the apps:

   ```sh
   cd terraformazure
   terraform init
   terraform plan
   terraform apply
   ```

   Use `terraform output` to see the frontend and API URLs and the API app's outbound IP addresses. Add those addresses to your MongoDB provider's network access list. Terraform creates the apps before images exist; the initial containers will become healthy after the first image push.

### Configure GitHub continuous deployment

Set these repository Actions secrets:

- `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`: an Azure identity configured for GitHub Actions OIDC federation. Its federated credential must trust this repository's `main` branch.

Set these repository Actions variables:

- `ACR_NAME`: the registry name without `.azurecr.io`.
- `AZURE_RESOURCE_GROUP`: the Terraform resource group name.
- `AZURE_API_APP_NAME`: `<app_name_prefix>-api`.
- `AZURE_WEB_APP_NAME`: `<app_name_prefix>-web`.

After setup, pushes to `main` build and push both images to ACR, then restart both apps to pull the new `latest` images. The deploy identity needs `AcrPush` on the registry and permission to restart the two web apps. Configure OIDC in Azure; do not create long-lived Azure client secrets for this workflow. Run the deployment workflow once after Terraform has provisioned the apps and role assignments.

## Configuration and credential note

The backend requires `MONGO_URI` and `JWT_SECRET`. Local Compose reads them from `.env`; Azure Terraform sets them as App Service settings from the ignored tfvars file. A MongoDB credential was previously committed in the repository. Rotate that database password before deploying, and use the new value in your secret configuration. Removing a secret from the current files does not erase it from Git history.
