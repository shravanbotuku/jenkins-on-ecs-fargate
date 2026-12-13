# jenkins-on-ecs-fargate

A reference implementation of a secure Jenkins platform on AWS ECS Fargate, built with Terraform.
Each environment (`dev`, `qa`, `prod`) has its own Jenkins in its own AWS account. Builds run on
short-lived agents: each build gets a fresh Fargate task with that environment's IAM role, and the
task is removed when the build ends.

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

## Architecture (one environment)

```mermaid
flowchart LR
  User((User)) -->|HTTPS| CF[Cloudflare DNS]
  CF --> ALB

  subgraph AWS["AWS account of one environment"]
    subgraph Public["Public subnets"]
      ALB[Load balancer<br/>HTTPS, HTTP redirects]
      NAT[NAT gateway]
    end
    subgraph Private["Private subnets"]
      Controller[Jenkins controller<br/>Fargate task]
      EFS[(EFS<br/>JENKINS_HOME)]
      Agents[Build agents<br/>one Fargate task per build]
    end
    CloudMap[Cloud Map<br/>controller.jenkins-cicd.local]
    SM[Secrets Manager<br/>/jenkins/&lt;env&gt;/...]
    ECR[ECR images]
  end

  ALB -->|8080| Controller
  Controller --- EFS
  Controller -->|starts and stops| Agents
  Agents -->|50000, found through| CloudMap
  CloudMap -.-> Controller
  Agents -->|this environment only| SM
  Agents --> NAT
  ECR -.->|images| Controller
  ECR -.->|images| Agents
```

`dev`, `qa` and `prod` are three copies of this picture, made from the same code with different
settings in `terraform/platform/params/<env>/`, and the same Jenkins image.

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
2. **Break-glass password (once per account).** Create the emergency admin password in Secrets Manager:

   ```powershell
   $pw = aws secretsmanager get-random-password --password-length 32 --exclude-punctuation --query RandomPassword --output text
   aws secretsmanager create-secret --name /jenkins/controller/break-glass-password --secret-string $pw
   ```

   It is kept out of Terraform so the password is not written to the state file.
3. **Infrastructure.** Run the `terraform-apply` workflow for the environment, with
   `controller_desired_count = 0`. While it waits for the certificate, add the validation CNAME in
   Cloudflare (see [Cloudflare records](terraform/platform/README.md#cloudflare-records)).
4. **Images.** Run the `build-images` workflow for the environment, with the tag set in `image_tag`
   (e.g. `v1`). The same tag is pushed to each environment's account, so qa and prod run the image
   that was tested in dev.
5. **Start Jenkins.** Set `controller_desired_count = 1` in `params/<env>/terraform.tfvars`
   through a pull request, then run `terraform-apply` again.
6. **DNS.** Point the environment's Jenkins CNAME in Cloudflare to the load balancer name
   (the `cloudflare_dns_records` output). Use DNS only, not proxied.

## Verify

1. Open the environment's Jenkins address and sign in as `admin` with the break-glass password.
2. The page header shows which environment this Jenkins is.
3. After an application is onboarded, run its job. In the ECS console the agent task appears during
   the build and is gone after it.

## Tear down

Run the `terraform-destroy` workflow for the environment. It ends with a check that the state is
empty. In `dev` and `qa` the ECR repositories are deleted with their images, so run `build-images`
again in the next session. Kept on purpose: the state bucket and the GitHub roles (bootstrap), the
break-glass secret, and the KMS key, which waits 7 days before AWS deletes it.

What bills by the hour while an environment is up: the NAT gateway, the load balancer and running
Fargate tasks. EFS bills by the GB stored. Check current prices in the AWS pricing calculator
before an apply.

## Results

Measured in this repository:

- The network, KMS and ECR part of the stack (41 resources at the time) was applied and destroyed
  through the GitHub workflows in `dev`, with two approvals each. After the destroy the account
  matched its earlier inventory.
- The full `dev` stack plans cleanly against the real account.
- CI checks every pull request: Terraform format, validate and tests, tflint, checkov, hadolint,
  yamllint and gitleaks.

Seen in production use of this pattern (not measured here): sized for 40-50 parallel builds, agent
cold start about 45 s, replaced build servers that peaked around 30% CPU, more than 90 secrets moved
to a layered Secrets Manager structure, and 20+ environments.

## Limits

- **Not yet run end to end.** Jenkins with agents has not been started from this repository yet.
  The Jenkins configuration was checked against the plugins' source code, not in a running Jenkins.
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
