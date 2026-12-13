# Onboarding applications

Application code lives in its own repositories. To build an application in an
environment, add one file to that environment's folder:

```
onboarding/dev/frontend.yaml     the frontend is built by the dev Jenkins
onboarding/qa/frontend.yaml      ... and by the qa Jenkins
onboarding/prod/frontend.yaml    ... and by the prod Jenkins
```

The file:

```yaml
name: frontend                                # job name
team: team-a                                  # folder the job goes in
repo: https://github.com/<org>/frontend.git   # the application's repository
jenkinsfile: Jenkinsfile                      # optional, the default is Jenkinsfile
description: Web frontend                     # optional
```

At startup, `seed.groovy` creates the folder `team-a` and a multibranch pipeline
`team-a/frontend`, which builds every branch of the repository. The pipeline
itself is the `Jenkinsfile` in the application repository. It asks for an agent
with `agent { label 'ecs' }`, so the same file works in every environment.

The folders are empty: no application is onboarded yet.
A change here takes effect when a new controller image is built and deployed.
