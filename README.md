# jenkins-on-ecs-fargate

A Jenkins platform on AWS ECS Fargate, built from scratch with Terraform.

In every organization I have worked with, Jenkins and its agents ran on EC2 instances that stayed up
all day, whether anyone was building or not. This repository is how I would set it up instead: no
build servers at all. Each build gets a fresh Fargate task as its agent, with only that
environment's permissions, and the task is gone when the build ends.

Each environment (`dev`, `qa`, `prod`) has its own Jenkins in its own AWS account, made from the
same code.

## The problem

A typical Jenkins setup has long-running build servers, one Jenkins for every environment, and one
set of credentials on the controller that every job can use. The servers sit idle most of the time,
need patching, and any job can reach any environment's secrets.

This design changes four things:

- **No build servers.** Agents are Fargate tasks that start for one build and then stop.
- **One Jenkins per environment.** Dev, qa and prod jobs never share a controller, an agent or an account.
- **No shared credentials.** An agent runs with its environment's IAM role and can read only that
  environment's secrets.
- **Everything in Git.** Infrastructure, Jenkins configuration and application onboarding are code,
  checked by CI before they are merged.

## Repository layout

| Folder | What is in it |
|---|---|
| [`terraform/`](terraform) | All AWS infrastructure, and nothing else |
| [`jenkins-platform/`](jenkins-platform) | Everything inside Jenkins: images, configuration as code (JCasC), onboarding |
| [`docs/adr/`](docs/adr) | Architecture decision records |
| `.github/` | CI workflows and Dependabot |

```
terraform/
├── bootstrap/                state bucket and GitHub roles, applied once per account
│   └── params/{dev,qa,prod}/
├── platform/                 everything else: network, EFS, load balancer, IAM, ECS, Jenkins service
│   └── params/{dev,qa,prod}/
└── modules/                  network, ecr
jenkins-platform/
├── controller/               controller image: Dockerfile, plugins.txt
├── agent/                    agent image
├── casc/                     sign-in, build agents, seed job (JCasC)
└── onboarding/{dev,qa,prod}/ applications each environment builds (empty for now)
```

Applications live in their own repositories. They are onboarded by adding one file to
`jenkins-platform/onboarding/<env>/` (see [onboarding](jenkins-platform/onboarding/README.md)).

## Architecture

Each environment is one AWS account with the same layout. This is `dev`; `qa` and `prod` are the
same picture with their own address range and settings in `terraform/platform/params/<env>/`.

### Overview

![AWS architecture of one environment: load balancer in public subnets, Jenkins controller, build agents and EFS in private subnets, with Secrets Manager, the deploy role and the platform services around them](docs/images/architecture.png)

Follow the numbers to see what happens from signing in to a build finishing.

### Network design

![Network of one environment: two availability zones, public and private subnets, the security group around each part, the port on every allowed connection, and how traffic leaves through the NAT gateway and the S3 gateway endpoint](docs/images/network.png)

Every connection Jenkins needs, with its port and the security group that allows it. Calls to AWS
APIs (ECS, ECR, Secrets Manager, STS, CloudWatch) leave through the NAT gateway. Image layers come
from S3 through the free gateway endpoint. The controller's name is answered by Cloud Map inside the
VPC.

The pictures are also in SVG ([overview](docs/images/architecture.svg),
[network](docs/images/network.svg)), which can be opened and edited in draw.io.

Why it is laid out this way:

- **Only two things live in the public subnets:** the load balancer and the NAT gateway. Jenkins,
  the agents and the disk are in private subnets with no public IP.
- **Private subnets are big on purpose (/22, about 1,000 addresses each).** Every Fargate task gets
  its own network interface and IP. When many builds run at once, the subnets do not run out of
  addresses.
- **Two availability zones.** Agents start in either zone, and EFS has a mount target in both, so
  the controller can be placed in either one.
- **NAT per environment.** `dev` and `qa` use one NAT gateway to keep cost down. `prod` has one per
  zone, so losing a zone does not stop builds.
- **S3 gateway endpoint.** ECR keeps image layers in S3, so pulling the Jenkins and agent images
  goes through the endpoint instead of the NAT gateway. It is free, and it keeps the biggest
  downloads off the NAT.
- **Flow logs** record all traffic in the VPC to CloudWatch, encrypted with the environment's key.
- **The default security group has no rules,** so nothing can use it by accident.
- **Address ranges do not overlap** (`10.20` dev, `10.30` qa, `10.40` prod). The environments can be
  joined later through a VPN or a transit gateway without renumbering anything.

### Traffic rules

Inbound rules only allow traffic from another security group, except the two public ports on the
load balancer.

| From | To | Port | Why |
|---|---|---|---|
| Internet | Load balancer | 443 | Jenkins web UI over HTTPS |
| Internet | Load balancer | 80 | Only to redirect to HTTPS |
| Load balancer | Controller | 8080 | Jenkins web UI |
| Agents | Controller | 50000 | Agent connection |
| Controller | EFS | 2049 | `JENKINS_HOME` over NFS |
| Controller, agents | Anywhere | All | Through the NAT: AWS APIs, Git, plugins, packages |
| Agents | Load balancer | 443 | Once per agent: its first call to the Jenkins URL goes out through the NAT and back in |

Nothing can reach an agent. Agents only make outbound connections.

### Life of a build

![Life of a build: the controller registers and runs an agent task through ECS, ECS pulls the image and starts the task, the agent connects back, reads this environment's secrets, assumes its deploy role, sends logs, and is stopped. Each call is coloured by the IAM role that allows it](docs/images/build-lifecycle.png)

Every call one build makes, in order. The colour says which IAM role allows it, and the orange bar
shows the only time the agent exists. ([SVG](docs/images/build-lifecycle.svg))

### Who can do what

Each part of the platform has its own IAM role, with only what it needs.

| Role | Used by | Can do |
|---|---|---|
| GitHub plan | Pull request workflow | Read-only. Plans Terraform, changes nothing. |
| GitHub apply | Apply and destroy workflows, only in an approved GitHub environment | Change the AWS account (approval and trust rule protect it) |
| Task execution | ECS, when it starts a task | Pull images, write logs, read the controller's own secrets (`/jenkins/controller/*`) |
| Controller | Jenkins controller | Register agent task definitions, start, stop and tag agent tasks **in this cluster only**, pass **only** the agent and execution roles, mount EFS **only** through its access point |
| Agent | Every build | Read `/jenkins/<env>/*` and `/jenkins/shared/*`, assume this environment's deploy role. Nothing else. |
| Deploy | Builds, through the agent role | Empty for now. Each application adds what it needs to deploy. Trusts only the agent role. |

The controller itself holds no build secrets and cannot deploy anything. Those permissions exist
only inside an agent, for the length of one build, and only for that environment.

All data at rest is encrypted with one KMS key per environment: EFS, CloudWatch logs, ECR images
and VPC flow logs.

### Delivery

![Delivery: a change goes from a feature branch to a pull request, where ci, secret-scan and terraform-plan run; after review and squash-merge, terraform-apply, build-images and terraform-destroy are started by hand and approved in GitHub, using OIDC roles in the AWS account](docs/images/delivery.png)

How a change gets from a branch to AWS. Pull requests are checked and planned automatically with a
read-only role. Anything that changes AWS is started by hand, waits for approval, and uses a role that
trusts only the GitHub environment. ([SVG](docs/images/delivery.svg))

## Design decisions

| Decision | Why | Record |
|---|---|---|
| Jenkins controller on Fargate, `JENKINS_HOME` on EFS | No server to patch. The disk survives a task restart. | [ADR 0001](docs/adr/0001-fargate-controller-on-efs.md) |
| Short-lived Fargate agents | Nothing runs between builds. Every build starts clean. | [ADR 0002](docs/adr/0002-short-lived-fargate-agents.md) |
| One Jenkins and one AWS account per environment | A dev job cannot reach prod, even if its Jenkinsfile asks to. | [ADR 0003](docs/adr/0003-one-jenkins-per-environment.md) |
| One Terraform stack, one params folder per environment | One copy of the code. An environment is a folder of settings. | [platform README](terraform/platform/README.md) |
| Plan on pull requests, apply only by hand with approval | Nothing changes in AWS without a reviewed plan. GitHub OIDC, no stored keys. | [workflows](.github/workflows) |
| Agents on Fargate Spot in `dev` and `qa` | Cheaper. If AWS takes the task back, the build is retried. | `agent_capacity_provider` in params |

## Deploy an environment

Only `dev` is deployed. `qa` and `prod` are not launched: they exist as settings
(`params/qa/`, `params/prod/`) to show that a new environment needs no new code, only its own
AWS account and the steps below. Every step after the first runs in GitHub Actions.

1. **Bootstrap (once per account).** Apply `terraform/bootstrap` with `params/<env>/` from a laptop
   (see its [README](terraform/bootstrap/README.md)). It creates the account's state bucket and its
   GitHub roles. Then, in GitHub:
   - create the GitHub environment `<env>` with required reviewers, and give it the variables
     `AWS_APPLY_ROLE_ARN` and `TF_STATE_BUCKET` from the outputs;
   - add the repository variables `AWS_PLAN_ROLE_ARN_<ENV>` and `TF_STATE_BUCKET_<ENV>`
     (for pull request plans), and add the environment to the matrix in `terraform-plan.yml`.

   `dev` was set up first and uses the repository variables `AWS_PLAN_ROLE_ARN`,
   `AWS_APPLY_ROLE_ARN` and `TF_STATE_BUCKET` (GitHub falls back to them when the
   environment has none of its own).
2. **Break-glass password (once per account).** Create the emergency admin password in Secrets
   Manager. It is kept out of Terraform so the password is never written to the state file.

   PowerShell:

   ```powershell
   $pw = aws secretsmanager get-random-password --password-length 32 --exclude-punctuation --query RandomPassword --output text
   aws secretsmanager create-secret --name /jenkins/controller/break-glass-password --secret-string $pw
   ```

   Bash (Linux, macOS, Git Bash):

   ```bash
   pw=$(aws secretsmanager get-random-password --password-length 32 --exclude-punctuation --query RandomPassword --output text)
   MSYS_NO_PATHCONV=1 aws secretsmanager create-secret --name /jenkins/controller/break-glass-password --secret-string "$pw"
   ```

   On Git Bash, keep `MSYS_NO_PATHCONV=1`. Without it, Git Bash turns `/jenkins/...` into a Windows
   path and the secret gets the wrong name.
3. **Infrastructure.** Run the `terraform-apply` workflow for the environment, with
   `controller_desired_count = 0`. Every run stops twice for approval in the GitHub environment:
   once before the plan, once before the apply. Read the plan in the run summary before the second
   approval. About 10 to 15 minutes.

   Near the end, the apply waits for the certificate (up to 30 minutes). Open the certificate in the
   ACM console, copy its CNAME name and value, and add them in Cloudflare as **DNS only**
   (see [Cloudflare records](terraform/platform/README.md#cloudflare-records)). It is validated a
   minute or two later and the apply carries on. You add this record only once.
4. **Images.** Run the `build-images` workflow for the environment, with the tag set in `image_tag`
   (e.g. `v1`). The same tag is pushed to each environment's account, so qa and prod run the image
   that was tested in dev. About 8 minutes.
5. **Start Jenkins.** Set `controller_desired_count = 1` in `params/<env>/terraform.tfvars`
   through a pull request, merge it, then run `terraform-apply` again. Jenkins takes 2 to 3 minutes
   to start.
6. **DNS.** In Cloudflare, add a CNAME for the environment's Jenkins name (e.g. `jenkins`) pointing
   to the load balancer name (the `cloudflare_dns_records` output). DNS only, not proxied.

   If the name does not open on your machine but works from public DNS, your router or computer
   has cached "this name does not exist" from before the record was there. Run
   `ipconfig /flushdns` (Windows), switch your browser to a public DNS (e.g. Cloudflare 1.1.1.1 in
   Chrome's secure DNS setting), or wait for the cache to expire.

## Verify

1. Open the environment's Jenkins address and sign in as `admin`. Read the password back with:

   ```bash
   MSYS_NO_PATHCONV=1 aws secretsmanager get-secret-value --secret-id /jenkins/controller/break-glass-password --query SecretString --output text
   ```

   (`MSYS_NO_PATHCONV=1` is only needed on Git Bash.)
2. The dashboard shows which environment this Jenkins is, and 0 executors: the controller itself
   never runs builds.
3. Create a pipeline job with this script and run it:

   ```groovy
   pipeline {
     agent { label 'ecs' }
     stages {
       stage('who am i') {
         steps {
           sh 'aws sts get-caller-identity'
           sh 'echo "ENVIRONMENT=$ENVIRONMENT"'
         }
       }
     }
   }
   ```

   The build waits a short while, then runs on a new agent. The output shows the agent's IAM role
   (`jenkins-cicd-agent`), not the controller's, and `ENVIRONMENT=dev`. In the ECS console the agent
   task appears during the build and is stopped after it.

## Tear down

1. Run the `terraform-destroy` workflow for the environment and approve it the same way as an
   apply. It ends with a check that the state is empty. About 10 to 15 minutes.
2. In Cloudflare, delete the Jenkins CNAME (it now points to a load balancer that does not exist).
   Keep the certificate validation CNAME, so the next apply is validated straight away.
3. Check that nothing is left. The workflow only knows what is in the state, so I also check the
   account itself:

   ```bash
   aws ecs list-clusters
   aws elbv2 describe-load-balancers --query 'LoadBalancers[].LoadBalancerName'
   aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'NatGateways[].NatGatewayId'
   aws efs describe-file-systems --query 'FileSystems[].FileSystemId'
   aws ec2 describe-vpcs --filters Name=tag:Project,Values=jenkins-on-ecs-fargate --query 'Vpcs[].VpcId'
   ```

   All of them should come back empty. A deleted ECS cluster can still show as `INACTIVE` for a
   while; that is normal and costs nothing.

In `dev` and `qa` the ECR repositories are deleted with their images, so run `build-images` again
in the next session. Jenkins jobs and build history live on EFS, so they are deleted too; the
configuration comes back from code on the next start.

Kept on purpose: the state bucket and the GitHub roles (bootstrap), the break-glass secret, and the
KMS key, which waits 7 days before AWS deletes it.

What bills by the hour while an environment is up: the NAT gateway, the load balancer and running
Fargate tasks. EFS bills by the GB stored. Check current prices in the AWS pricing calculator
before an apply.

## Results

What I ran and measured in this repository (`dev`, us-east-1, December 2026):

- The full stack, 66 resources, was applied through the GitHub workflows, with an approval before
  the plan and before the apply. Nothing was applied from a laptop.
- Jenkins came up healthy behind the load balancer on the first start. Sign-in, HTTPS, the HTTP to
  HTTPS redirect and "no anonymous access" all worked.
- Three pipeline builds ran on Fargate Spot agents. Each agent opened its build connection to the
  controller inside the VPC, through Cloud Map (`controller.jenkins-cicd.local:50000`), and ran as
  the agent's IAM role.
- Agent cold start, from Jenkins starting the task to the agent connected: about 26 seconds
  (one measured run, Fargate Spot, 233 MB agent image, 9 seconds of that was the image pull).
- Everything was destroyed the same day. I checked the account afterwards and nothing was left
  running.
- CI checks every pull request: Terraform format, validate and tests, tflint, checkov, hadolint,
  yamllint and gitleaks.

## What broke on the first run

Two IAM permissions were missing from the controller role. Both were found by running it, not by
reading the code.

1. **`ecs:TagResource`.** The first build never got an agent. The Jenkins log showed
   `AccessDenied` when the amazon-ecs plugin registered the agent's task definition, because it
   adds tags. Fixed in [#17](https://github.com/shravanbotuku/jenkins-on-ecs-fargate/pull/17).
2. **`ecs:ListTagsForResource`.** This one only showed up on the second build. The first build
   creates the agent task definition; every build after that reuses it and reads its tags back.
   One successful build would never have caught it. Fixed in
   [#18](https://github.com/shravanbotuku/jenkins-on-ecs-fargate/pull/18).

Lesson I keep: test the second run, not only the first.

Seen in production use of this pattern (not measured here): sized for 40-50 parallel builds, agent
cold start about 45 s, replaced build servers that peaked around 30% CPU, more than 90 secrets moved
to a layered Secrets Manager structure, and 20+ environments.

## Limits

- **The load balancer is public.** It is internet-facing, protected by HTTPS and the Jenkins
  sign-in only. The next step is an internal load balancer with AWS Client VPN.
- **Onboarding is not tested with a real application yet.** The seed job runs, but no application
  has been onboarded so far. That is the next part of this project.
- **One measured run.** The cold start above is one build, not an average under load.
- **Only dev is deployed.** `qa` and `prod` are settings only, and need their own AWS accounts.
- **Single controller per environment.** EFS allows one writer, so an update stops Jenkins briefly.
- **No image builds on the agents.** Fargate has no Docker daemon. Building images needs a tool
  such as kaniko or BuildKit in its own task. Not included.
- **Cold starts.** A fresh agent is slower to start than a warm one.
- **Sign-in.** One local break-glass admin. Single sign-on and roles per team are not built yet.
- **Changes need a new image.** JCasC and onboarding are baked into the controller image, so a
  change takes effect after `build-images` and a redeploy.

## License

[MIT](LICENSE)
