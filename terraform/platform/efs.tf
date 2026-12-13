# Disk for JENKINS_HOME (jobs, build history, config).
# It is destroyed with everything else each day. JCasC rebuilds the config,
# so only the build history is lost.
resource "aws_efs_file_system" "jenkins_home" {
  #checkov:skip=CKV2_AWS_18:No backups. The config is rebuilt from code, and build history is not needed.
  encrypted  = true
  kms_key_id = aws_kms_key.platform.arn

  tags = { Name = "${var.name}-jenkins-home" }
}

# One mount point per private subnet, so tasks in any zone can reach the disk.
resource "aws_efs_mount_target" "jenkins_home" {
  count = length(module.network.private_subnet_ids)

  file_system_id  = aws_efs_file_system.jenkins_home.id
  subnet_id       = module.network.private_subnet_ids[count.index]
  security_groups = [aws_security_group.efs.id]
}

# The controller sees only /jenkins_home on the disk, and always acts as user 1000 (the Jenkins user).
resource "aws_efs_access_point" "jenkins_home" {
  file_system_id = aws_efs_file_system.jenkins_home.id

  posix_user {
    uid = 1000
    gid = 1000
  }

  root_directory {
    path = "/jenkins_home"

    creation_info {
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "0755"
    }
  }
}
