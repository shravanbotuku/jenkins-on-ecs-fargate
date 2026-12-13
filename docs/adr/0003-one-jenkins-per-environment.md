# 0003: One Jenkins and one AWS account per environment

**Status:** accepted

## Context

A single Jenkins can serve every environment with folders and one agent template per environment.
But a pipeline picks its agent by label, and the label is written in the application's
`Jenkinsfile`. Anyone who can push to an application repository can write `label 'prod'`, and the
build then runs with the prod role. Folder permissions cannot stop that.

## Decision

Run one Jenkins per environment (`dev`, `qa`, `prod`), each in its own AWS account:

- The Terraform code is the same. Each environment is a folder of settings, `terraform/platform/params/<env>/`.
- The Jenkins image is the same. The task tells Jenkins its environment, and the seed job
  creates only the applications listed in `onboarding/<env>/`.
- Each controller can start only its own environment's agents, and those can read only its own
  environment's secrets.

## Consequences

- A dev job cannot reach qa or prod resources, whatever its `Jenkinsfile` says. AWS refuses it.
- Jobs, build history and sign-ins are fully separate per environment.
- An application is onboarded per environment, so it can reach prod later than dev.
- One image is built once and pushed to every account, so prod runs what was tested.
- Three controllers, load balancers and NAT gateways cost more than one. Only dev runs for this project;
  qa and prod exist as settings, to show that a new environment is a params folder and one workflow run.
- Each account needs its own bootstrap and GitHub environment.
