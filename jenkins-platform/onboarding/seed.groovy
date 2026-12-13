// Job DSL seed script. Jenkins runs it at startup (see casc/jobs.yaml).
// It reads the application files of this environment, onboarding/<env>/*.yaml,
// and creates a folder per team with a multibranch pipeline for each application.
// The pipeline runs the Jenkinsfile in the application's own repository.
import org.yaml.snakeyaml.Yaml

def environment = System.getenv('ENVIRONMENT')
def dir = new File("/usr/share/jenkins/ref/onboarding/${environment}")

dir.eachFileMatch(~/.*\.yaml/) { file ->
    def app = new Yaml().load(file.text)

    folder(app.team) {
        description("Applications of ${app.team}")
    }

    multibranchPipelineJob("${app.team}/${app.name}") {
        description(app.description ?: '')
        branchSources {
            git {
                id(app.name)
                remote(app.repo)
            }
        }
        factory {
            workflowBranchProjectFactory {
                scriptPath(app.jenkinsfile ?: 'Jenkinsfile')
            }
        }
    }
}
