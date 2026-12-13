# Jenkins LTS (2.580.3) with Java 21, pinned by digest.
# One image for every environment. The task tells it which environment it is
# (ENVIRONMENT and the other variables set in terraform/platform/controller.tf).
# Build from the jenkins-platform folder:  docker build -f controller/Dockerfile .
FROM jenkins/jenkins@sha256:161ec15b027ea80911256552191034bf2aaede1aa39dd06ca1fef60d9b585be5

# Skip the setup wizard. The configuration comes from code.
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/ref/casc

COPY controller/plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Configuration as code: sign-in, build agents and the seed job.
COPY casc/ /usr/share/jenkins/ref/casc/
# The seed script and the applications onboarded in each environment.
COPY onboarding/ /usr/share/jenkins/ref/onboarding/
