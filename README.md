# Amazon EKS blue/green node group migration

Upgrade one EKS cluster from **1.35 to 1.36**. Start with two blue workers,
move [Stock Ticker](https://github.com/johnbedeir/stock-ticker) to green,
and keep blue available for a 60-minute health check before deleting it.

## 1. Create EKS and ECR

Put this project at the root of its own GitHub repository. Leave the control
plane and blue workers at `1.35` in
[`infra/terragrunt/terragrunt.hcl`](infra/terragrunt/terragrunt.hcl).
Terraform code lives in [`infra/terraform/`](infra/terraform/), with modules
for networking, EKS, and ECR/deployment access.
The EKS API is reachable from any IPv4 address so GitHub-hosted runners can
deploy. Kubernetes access still requires AWS authentication and authorization.

```bash
cd infra/terragrunt
terragrunt run --all -- init
terragrunt run --all -- plan
# Review the plan before applying.
terragrunt run --all -- apply
terragrunt output -raw ecr_repository_url
aws eks update-kubeconfig --region us-east-1 --name eks-blue-green-lab
kubectl get nodes -L pool
kubectl create namespace stock-ticker
```

Terraform state is stored only in `infra/terraform.tfstate`. There is no S3
bucket or remote backend to set up. Use the same checkout and state file for
every apply and for teardown. The lab creates billable AWS resources.

## 2. Set up GitHub Actions

1. In AWS IAM, create an access key for the Terraform-created user
   `eks-blue-green-lab-github-actions`. In **Settings → Secrets and variables →
   Actions**, add `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` as secrets.
2. Under **Variables**, add `ECR_REPOSITORY_URL` using the Terraform output.
   Copy the entire URL, including `/eks-blue-green-lab/stock-ticker`.
3. In **Actions**, run **Stock Ticker CI** on `main`. [CI](.github/workflows/ci.yml)
   tests, builds, and pushes to private ECR, then calls [CD](.github/workflows/cd.yml)
   to deploy that exact image with Helm on a GitHub-hosted runner. App changes
   merged to `main` repeat this automatically. Infrastructure changes are
   applied manually.

Use `/health` for the demo. No stock API key is needed.

```bash
helm list -n stock-ticker
kubectl -n stock-ticker get pods -o wide
kubectl -n stock-ticker exec deploy/stock-ticker -- wget -qO- http://stock-ticker/health
```

## 3. PR 1: Upgrade the control plane

Check EKS **Upgrade insights**. In a new branch, change only `cluster_version`
to `"1.36"`. From `infra/terragrunt/`, run `terragrunt run --all -- plan` before
merging. Only the control plane should change. After merging, pull `main` and
run `terragrunt run --all -- apply` from the same directory.

```bash
kubectl version
kubectl get nodes -L pool
```

The server should be 1.36; blue workers should still be 1.35. Leave the pinned
add-ons unchanged during the migration.

## 4. PR 2: Add green

From the updated `main`, create a new branch and uncomment `green` in
`node_groups`. Keep blue unchanged. Use the same plan and apply commands as
in PR 1. Review the plan before merging: it should only add green.

```bash
kubectl get nodes -L pool
kubectl -n kube-system get pods -o wide
```

Wait for both green nodes to be `Ready` at 1.36.

## 5. Cordon, drain, and watch for 60 minutes

Use the K9s Nodes view (`:nodes`) or run the commands below. Cordon both blue
nodes first, then drain them **one at a time**. Replace `BLUE_NODE_NAME` with a
blue node name. Check the app has two ready replicas before draining the next node.

```bash
kubectl get nodes -L pool
kubectl cordon -l pool=blue
kubectl drain BLUE_NODE_NAME --ignore-daemonsets --timeout=10m
kubectl -n stock-ticker rollout status deployment/stock-ticker
kubectl -n stock-ticker get pods -o wide
```

Once both replicas are ready on green, **start the 60-minute observation
period**. Keep blue cordoned and running. Watch pods in K9s or with
`kubectl -n stock-ticker get pods -o wide --watch`, and repeat the health check
from step 2 throughout the hour. If health degrades, hold off on deleting blue
and run `kubectl uncordon -l pool=blue` to restore its scheduling capacity.

## 6. PR 3: Remove blue

After 60 healthy minutes, create a new branch from `main` and remove `blue`
from `node_groups`. Use the same plan and apply commands as in PR 1. The plan
should only delete blue. After applying, verify with `kubectl get nodes -L pool`
and the app health check. Managed add-on upgrades can follow in a separate change.

## Tear down

Delete the lab IAM user's access key in AWS and remove the GitHub secrets.
Then run from the project root:

```bash
helm uninstall stock-ticker -n stock-ticker
kubectl delete namespace stock-ticker
terragrunt --working-dir infra/terragrunt destroy
```

Destroy also deletes the demo images in ECR.
