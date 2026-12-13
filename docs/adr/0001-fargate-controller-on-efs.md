# 0001: Jenkins controller on Fargate, with JENKINS_HOME on EFS

**Status:** accepted

## Context

The controller needs a place to run and a disk for `JENKINS_HOME` that survives a restart.
The usual choice is an EC2 instance with an EBS volume.

## Decision

Run the controller as one Fargate task. Keep `JENKINS_HOME` on an encrypted EFS file system,
mounted through an access point with IAM authorization.

## Consequences

- No instance to patch or size. A failed task is replaced by ECS.
- The disk can be reached from any zone, so a new task can start in a different zone.
- EFS allows one writer only. The service stops the old task before it starts a new one,
  so an update causes a short outage.
- EFS is slower than EBS for many small files. For one controller with little history this is fine.
- In this project EFS is destroyed each day with the rest. The configuration comes back from
  code (JCasC); only the build history is lost.
