# DevOps & Cloud Engineering Projects

A centralized repository containing practical, hands-on DevOps and Cloud Engineering projects, automation scripts, infrastructure workflows, and operational tooling.

---

## 📌 Projects Directory

| # | Project Name | Tech Stack | Description | Status |
| :---: | :--- | :--- | :--- | :---: |
| **01** | [**Nginx Log Analyser**](./project1-nginx-logs-analyser) | `Bash`, `awk`, `grep`, `sort` | Automated shell script to parse Nginx access logs and report top IPs, requested paths, response codes, and user agents. | ✅ Completed |
| **02** | [**Server Performance Stats**](./project2-server-performance-stats) | `Bash`, `awk`, `ps`, `top`, `df`, `free` | Lightweight system health analysis tool reporting CPU, Memory, Disk usage, top consuming processes, and OS metrics. | ✅ Completed |
| **03** | [**AWS IaC File Processing Pipeline**](./project3-aws-iac-file-processing) | `Terraform`, `AWS S3`, `SQS`, `Lambda`, `Python` | Asynchronous event-driven file processing pipeline that buffers bursts with SQS, aggregates metrics with Lambda, and isolates errors with a DLQ. | ✅ Completed |

---

## 📁 Repository Structure

Each project is self-contained in its own directory with its own source code, sample data, and dedicated documentation:

```text
devops-projects/
├── project1-nginx-logs-analyser/          # Project 1: Nginx Access Log Analysis
│   ├── nginx-logs-analyser.sh             # Core shell script
│   ├── nginx-access.log.txt               # Sample access logs
│   └── README.md                          # Project-specific documentation
│
├── project2-server-performance-stats/     # Project 2: Server Performance Stats
│   ├── server-stats.sh                    # System performance monitor script
│   └── README.md                          # Project-specific documentation
│
├── project3-aws-iac-file-processing/      # Project 3: Serverless Asynchronous File Processing
│   ├── terraform/                         # Terraform IaC definitions
│   ├── src/                               # Lambda Python worker source code
│   ├── sample-data/                       # Sample test datasets
│   └── README.md                          # Project-specific documentation
│
└── README.md                              # Main repository index (this file)
```

---

## 🛠️ Technologies & Tools

- **Scripting & Automation**: Bash, Linux POSIX Utilities (`awk`, `sed`, `grep`, `sort`, `uniq`, `ps`, `top`), Python
- **Version Control**: Git, GitHub
- **Cloud & DevOps**: AWS (S3, SQS, Lambda, CloudWatch, IAM), Docker, Kubernetes, Terraform (IaC), CI/CD Pipelines

---

## 🚀 Getting Started

### 1. Clone the Repository
```bash
git clone https://github.com/<YOUR_USERNAME>/devops-projects.git
cd devops-projects
```

### 2. Navigate to Any Project
Each folder contains its own instructions and standalone executables. For example:

* **Project 1 (Log Analyser):**
  ```bash
  cd project1-nginx-logs-analyser
  chmod +x nginx-logs-analyser.sh
  ./nginx-logs-analyser.sh
  ```

* **Project 2 (Server Performance Stats):**
  ```bash
  cd project2-server-performance-stats
  chmod +x server-stats.sh
  ./server-stats.sh
  ```

* **Project 3 (AWS IaC File Processing Pipeline):**
  ```bash
  cd project3-aws-iac-file-processing/terraform
  terraform init
  terraform plan
  terraform apply
  ```
