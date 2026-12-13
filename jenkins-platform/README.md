# jenkins-platform

Everything that runs inside Jenkins: the two images, the configuration as code (JCasC)
and the onboarding of applications. The AWS side (network, ECS, IAM) is in `terraform/`.

Each environment (`dev`, `qa`, `prod`) has its own Jenkins, in its own AWS account.
All of them run the same image. The task tells Jenkins which environment it is
(the `ENVIRONMENT` variable), and the seed job creates only that environment's applications.

| Folder | What is in it |
|---|---|
| `controller/` | Controller image: `Dockerfile` and `plugins.txt` (pinned plugin versions) |
| `agent/` | Agent image: inbound agent with git, AWS CLI and jq |
| `casc/` | Jenkins configuration: `security.yaml` (sign-in), `clouds.yaml` (build agents), `jobs.yaml` (runs the seed) |
| `onboarding/` | Seed script, and one folder per environment with the applications it builds (empty for now) |

## Plugins

| Plugin | Why |
|---|---|
| `configuration-as-code` | Reads the files in `casc/` |
| `amazon-ecs` | Starts a Fargate task for each build |
| `job-dsl` | Lets the seed script create jobs |
| `workflow-aggregator` | Pipelines (`Jenkinsfile`) |
| `git` | Checks out application repositories |

## Sign-in

One local break-glass account, `admin`. Its password is in Secrets Manager
(`/jenkins/controller/break-glass-password`) and ECS gives it to the task at startup.
Only signed-in users can use Jenkins. Single sign-on and roles per team are not built yet.

## Build the images

CI does this with the `build-images` workflow. By hand, from this folder:

```powershell
docker build -f controller/Dockerfile -t jenkins-controller .
docker build -f agent/Dockerfile -t jenkins-agent .
```
