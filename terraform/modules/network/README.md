# network module

Creates the VPC for the platform: public and private subnets in two zones, an internet gateway, a NAT gateway, a free S3 endpoint and VPC flow logs.

```mermaid
flowchart TB
  Internet((Internet))
  subgraph VPC["VPC 10.20.0.0/16"]
    subgraph Public["Public subnets: load balancer and NAT gateway"]
      NAT[NAT gateway]
    end
    subgraph Private["Private subnets: Jenkins, agents, EFS"]
      Tasks[Fargate tasks]
    end
    S3[S3 endpoint]
  end
  Internet <--> Public
  Tasks -->|outbound only| NAT --> Internet
  Tasks -->|image layers| S3
```

| Subnets | Example ranges | Route to the internet | What runs there |
|---|---|---|---|
| Public | `10.20.0.0/24`, `10.20.1.0/24` | Internet gateway | Load balancer, NAT gateway |
| Private | `10.20.16.0/22`, `10.20.20.0/22` | NAT gateway (outbound only) | Jenkins controller, agents, EFS |

## Choices

| Choice | Why |
|---|---|
| Private subnets are `/22` | Every Fargate task takes one IP address, and parallel builds need many. |
| One NAT gateway by default | It is cheaper. With `single_nat_gateway = false` each zone gets its own, so a zone failure stays inside that zone. |
| Free S3 endpoint | Container images are stored in S3, so image downloads skip the NAT gateway, which charges per GB. |
| Default security group emptied | Nothing can use it by mistake. |
| Flow logs for all traffic | They help when investigating a security problem. |

## Usage

```hcl
module "network" {
  source = "../modules/network"

  name                 = "jenkins-cicd"
  vpc_cidr             = "10.20.0.0/16"
  single_nat_gateway   = true
  flow_log_kms_key_arn = module.kms.key_arns["shared"]
}
```

Optional: `flow_log_retention_days` (default 365).

## Tests

The tests plan the module against a fake AWS provider, so they need no account:

```powershell
terraform init -backend=false
terraform test
```

They check the subnet ranges, the NAT gateway count for one and for two zones, and that a VPC range other than `/16` is rejected.
