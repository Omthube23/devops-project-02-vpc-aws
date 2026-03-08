<div align="center">

# 🏗️ DevOps Project 02
## Deploy Scalable VPC Architecture on AWS Cloud

![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![VPC](https://img.shields.io/badge/Amazon-VPC-8C4FFF?style=for-the-badge&logo=amazonaws&logoColor=white)
![EC2](https://img.shields.io/badge/Amazon-EC2-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-Web_Server-D22128?style=for-the-badge&logo=apache&logoColor=white)
![CloudWatch](https://img.shields.io/badge/CloudWatch-Monitoring-FF4F8B?style=for-the-badge&logo=amazonaws&logoColor=white)

> **Production-grade, Highly Available, Auto-Scalable** web application infrastructure on AWS with dual VPC architecture, Bastion Host access, Transit Gateway peering, and full CloudWatch observability.

</div>

---

## 📐 Architecture Diagram


<img width="1740" height="1070" alt="image" src="https://github.com/user-attachments/assets/603d403d-5d3f-4883-9848-fbfd622b56c4" />

---

## 🎯 Project Goal

Deploy a **modular and scalable Virtual Network Architecture** using Amazon VPC that covers:

- Dual VPC design with Transit Gateway peering (no public internet between VPCs)
- Auto Scaling Group behind a Network Load Balancer
- Secure Bastion Host access pattern for private EC2 instances
- Golden AMI with pre-baked dependencies for fast scale-out
- Full CloudWatch observability with VPC Flow Logs and custom memory metrics

---

## 🗺️ Architecture Overview

```
                            INTERNET
                               │
                          [Route 53]
                        CNAME → NLB DNS
                               │
                    ┌──────────▼──────────┐
                    │  Internet Gateway   │
                    │   (VPC 2 - App)     │
                    └──────────┬──────────┘
                               │
                    ╔══════════▼═══════════╗
                    ║     PUBLIC SUBNET    ║
                    ║  ┌───────────────┐   ║
                    ║  │  Network Load │   ║
                    ║  │  Balancer     │   ║
                    ║  └──────┬────────┘   ║
                    ║         │            ║
                    ║  ┌──────▼────────┐   ║
                    ║  │  NAT Gateway  │   ║
                    ║  └───────────────┘   ║
                    ╠══════════════════════╣
                    ║    PRIVATE SUBNET    ║
                    ║  (Auto Scaling Grp)  ║
                    ║  ┌────┐  ┌────┐      ║
                    ║  │EC2 │  │EC2 │...   ║
                    ║  │AZ-a│  │AZ-b│      ║
                    ║  └────┘  └────┘      ║
                    ╚══════════════════════╝
                          VPC 2: 172.32.0.0/16
                                  │
                        [Transit Gateway]
                                  │
                    ╔═════════════▼═══════════╗
                    ║      VPC 1: Bastion     ║
                    ║      192.168.0.0/16     ║
                    ║  ┌──────────────────┐   ║
                    ║  │   Bastion Host   │   ║
                    ║  │ (Public + EIP)   │   ║
                    ║  └──────────────────┘   ║
                    ╚═════════════════════════╝
```

---

## 🧩 Components Explained

| Component | Details |
|---|---|
| **VPC 1 (Bastion)** | `192.168.0.0/16` — Isolated VPC for admin access only |
| **VPC 2 (App)** | `172.32.0.0/16` — Application VPC with public + private subnets |
| **Transit Gateway** | Private VPC-to-VPC routing; no internet exposure |
| **Internet Gateway** | Inbound/outbound internet for public subnets in both VPCs |
| **NAT Gateway** | Outbound-only internet from private subnets (code pulls, updates) |
| **Bastion Host** | Jump server in public subnet with EIP; only entry point to private EC2s |
| **Golden AMI** | Pre-baked AMI with Apache, Git, CW Agent, SSM Agent installed |
| **Launch Configuration** | ASG template using Golden AMI + Userdata to pull app code |
| **Auto Scaling Group** | Min: 2, Max: 4 — spans AZ-1a and AZ-1b for high availability |
| **Network Load Balancer** | Public-facing, routes traffic to ASG Target Group |
| **Target Group** | Bridges NLB → ASG instances (port 80) |
| **Route 53** | DNS CNAME record pointing domain → NLB DNS name |
| **S3 Bucket** | Stores app config; pulled by EC2 at launch via IAM role (least privilege) |
| **CloudWatch** | VPC Flow Logs, custom memory metrics, Apache access/error logs |
| **SSM Session Manager** | Keyless shell access to private instances via AWS Console |

---

## 🔐 Security Design

```
Internet
  │
  ▼  Port 443/80 only
[NLB] ──────────────────────► App Servers (Port 80 from NLB SG only)
                                           (Port 22 from Bastion SG only)
[Bastion] ◄── Port 22 from Admin IP only
  │
  └──► SSH to private instances

IAM Role on EC2:
  ✅ S3:GetObject on specific bucket prefix
  ✅ ssm:* (Session Manager)
  ❌ No S3 Full Access
  ❌ No admin permissions
```

**Security layers:**
- App servers **never** have public IPs
- Bastion SG allows port 22 **only from your IP** (not `0.0.0.0/0`)
- NLB SG allows port 80/443 from internet; passes only to Target Group
- Private instances allow port 22 **only from Bastion SG**
- IAM uses least-privilege — scoped S3 access, no wildcards
- VPC Flow Logs capture all traffic for audit

---

## 📈 Scalability & HA Design

```
Normal traffic:
  [NLB] → [EC2 AZ-a] + [EC2 AZ-b]  ← Min 2 instances

Traffic spike:
  ASG triggers scale-out
  [NLB] → [EC2 AZ-a] + [EC2 AZ-b] + [EC2 AZ-a] + [EC2 AZ-b]
                                        ↑ Max 4 instances

New instance boot flow:
  1. ASG launches from Golden AMI
  2. Userdata runs → pulls app code from S3/repo
  3. Apache starts → serves app
  4. NLB health check passes → instance added to Target Group
  5. Traffic starts flowing → ✅
```

---

## ⚙️ Pre-Deployment Setup

### 1. Create the Golden AMI

Run the Golden AMI setup script on a base EC2 instance (Amazon Linux 2):

```bash
chmod +x scripts/golden-ami-setup.sh
sudo ./scripts/golden-ami-setup.sh
```

This installs:
- ✅ AWS CLI v2
- ✅ Apache Web Server (httpd)
- ✅ Git
- ✅ Amazon CloudWatch Agent (with memory + disk metrics)
- ✅ AWS SSM Agent
- ✅ Custom memory metrics cron job

After the script completes → **Stop the instance → Create AMI** from AWS Console.

### 2. Custom Memory Metrics

The script `/opt/scripts/push-memory-metrics.sh` runs every minute via cron and pushes:
- `MemoryUsedPercent`
- `MemoryUsedMB`

to CloudWatch under namespace `CustomEC2Metrics`.

---

## 🚀 VPC Deployment Steps

### Step 1 — VPC & Networking

```bash
# VPC 1 (Bastion)
CIDR: 192.168.0.0/16
Public Subnet: 192.168.1.0/24 (for Bastion Host)

# VPC 2 (App)
CIDR: 172.32.0.0/16
Public Subnet 1a:  172.32.1.0/24
Public Subnet 1b:  172.32.2.0/24
Private Subnet 1a: 172.32.10.0/24
Private Subnet 1b: 172.32.11.0/24
```

### Step 2 — Gateways

| Resource | VPC | Purpose |
|---|---|---|
| Internet Gateway | Both VPCs | Public subnet internet access |
| NAT Gateway | VPC 2 (Public subnet) | Private subnet outbound internet |
| Transit Gateway | Attached to both VPCs | Private VPC-to-VPC routing |

### Step 3 — Route Tables

```
Public Subnet Route Table (VPC 2):
  0.0.0.0/0  →  Internet Gateway

Private Subnet Route Table (VPC 2):
  0.0.0.0/0         →  NAT Gateway
  192.168.0.0/16    →  Transit Gateway

VPC 1 Route Table:
  0.0.0.0/0         →  Internet Gateway
  172.32.0.0/16     →  Transit Gateway
```

### Step 4 — VPC Flow Logs

```
CloudWatch Log Group: /aws/vpc/flowlogs
  └── Log Stream: vpc1-bastion-flowlogs
  └── Log Stream: vpc2-app-flowlogs
```

Enable Flow Logs on both VPCs → destination: CloudWatch Log Group.

### Step 5 — Bastion Host

```
Instance Type: t2.micro
AMI:           Amazon Linux 2 (or Golden AMI)
Subnet:        VPC 1 Public Subnet
Security Group: Allow port 22 from <YOUR_IP>/32 only
Elastic IP:    Allocate and associate
```

### Step 6 — Launch Configuration (ASG)

```
AMI:           Golden AMI (created in Pre-Deployment)
Instance Type: t2.micro
Userdata:      scripts/userdata.sh
IAM Role:      EC2Role-S3ReadOnly-SSM
Security Group:
  - Port 22 from Bastion Security Group
  - Port 80 from NLB Security Group
Key Pair:      Your existing key pair
```

### Step 7 — Auto Scaling Group

```
Min:          2
Max:          4
Subnets:      Private Subnet AZ-1a, Private Subnet AZ-1b
Health Check: ELB (Target Group)
```

### Step 8 — Load Balancer

```
Type:     Network Load Balancer
Scheme:   Internet-facing
Subnets:  Public Subnet AZ-1a, Public Subnet AZ-1b
Listener: TCP Port 80 → Target Group
```

### Step 9 — Route 53

```
Record Type:  CNAME
Name:         app.yourdomain.com
Value:        <NLB DNS Name>
TTL:          300
```

---

## ✅ Validation

### 1. Bastion Host SSH Access

```bash
# From your local machine
ssh -i your-key.pem ec2-user@<BASTION_EIP>

# From Bastion, SSH into private instance
ssh -i your-key.pem ec2-user@<PRIVATE_EC2_IP>
```

### 2. SSM Session Manager (no SSH key needed)

```
AWS Console → EC2 → Instances → Select Private Instance
→ Connect → Session Manager → Connect
```

### 3. Application Access

```bash
# From browser
http://app.yourdomain.com

# Or directly via NLB DNS
http://<NLB-DNS-NAME>

# Health check
curl http://app.yourdomain.com/health.html
# Expected: OK
```

---

## 📊 Monitoring

| Metric | Location |
|---|---|
| VPC Flow Logs | CloudWatch → Log Groups → `/aws/vpc/flowlogs` |
| Memory Usage | CloudWatch → Metrics → `CustomEC2Metrics` |
| Apache Access Logs | CloudWatch → Log Groups → `/ec2/apache/access` |
| Apache Error Logs | CloudWatch → Log Groups → `/ec2/apache/error` |
| ASG Scaling Events | CloudWatch → Events |

---

## 📁 Project Structure

```
devops-project-02-vpc-aws/
├── README.md                        ← You are here
├── docs/
│   └── architecture.svg             ← Architecture diagram
├── html-web-app/
│   └── index.html                   ← Web application
└── scripts/
    ├── golden-ami-setup.sh          ← Golden AMI bootstrap
    ├── userdata.sh                  ← EC2 Userdata (ASG launch)
    └── push-memory-metrics.sh       ← CloudWatch custom metrics
```

---
---

## 📁 Screenshots

<img width="1903" height="879" alt="Screenshot 2026-03-08 130549" src="https://github.com/user-attachments/assets/8178808d-da6e-4df5-a964-9a7d43e5f921" />

<img width="1911" height="1030" alt="Screenshot 2026-03-07 015949" src="https://github.com/user-attachments/assets/32988f56-c447-4905-98e3-4fb2f7aa67ef" />

---
## 🔧 Tech Stack

![Amazon EC2](https://img.shields.io/badge/Amazon_EC2-FF9900?style=flat-square&logo=amazonaws&logoColor=white)
![Amazon VPC](https://img.shields.io/badge/Amazon_VPC-8C4FFF?style=flat-square&logo=amazonaws&logoColor=white)
![Amazon Route53](https://img.shields.io/badge/Route_53-8C4FFF?style=flat-square&logo=amazonaws&logoColor=white)
![CloudWatch](https://img.shields.io/badge/CloudWatch-FF4F8B?style=flat-square&logo=amazonaws&logoColor=white)
![S3](https://img.shields.io/badge/Amazon_S3-569A31?style=flat-square&logo=amazonaws&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-D22128?style=flat-square&logo=apache&logoColor=white)
![Amazon Linux](https://img.shields.io/badge/Amazon_Linux_2-FF9900?style=flat-square&logo=amazonaws&logoColor=white)

---

## 📚 References

- [Original Project by NotHarshhaa](https://github.com/NotHarshhaa/DevOps-Projects/tree/master/DevOps-Project-02)
- [Project Guide](https://projects.prodevopsguytech.com/blog/DevOps-Project-02)
- [AWS VPC Documentation](https://docs.aws.amazon.com/vpc/)
- [AWS Transit Gateway](https://docs.aws.amazon.com/vpc/latest/tgw/what-is-transit-gateway.html)
- [Amazon CloudWatch Agent](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/Install-CloudWatch-Agent.html)

---

<div align="center">

**Practiced as part of the [ProDevOpsGuy DevOps Projects Series](https://projects.prodevopsguytech.com)**

⭐ If this helped you, consider starring the repo!

</div>
