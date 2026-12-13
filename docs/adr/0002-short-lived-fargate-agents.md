# 0002: Short-lived Fargate agents instead of a static pool

**Status:** accepted

## Context

Static build servers run all day, need patching, and keep state between builds.
One build can leave behind files or credentials that the next build picks up.

## Decision

Use the amazon-ecs plugin to start one Fargate task for each build and stop it afterwards.
Each environment's Jenkins has one agent template, label `ecs`, and its agents run with that
environment's IAM role. An application's `Jenkinsfile` asks for `agent { label 'ecs' }`, so the
same file works in every environment.

## Consequences

- Nothing runs, or bills, between builds.
- Every build starts from a clean image.
- Each environment's builds run in their own Jenkins and account (see ADR 0003).
- Agents take longer to start than warm ones.
- Fargate has no Docker daemon, so building container images needs a separate tool (kaniko or BuildKit).
- `dev` and `qa` run on Fargate Spot to save cost. AWS can take a Spot task back, so a build may need a retry.
