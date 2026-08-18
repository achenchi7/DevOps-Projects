# Project Guide: Asynchronous Cloud Data Ingestion & Processing Pipeline

---

## 1. Executive Summary & The Problem Statement

### The Real-World Scenario
In modern cloud architectures, applications frequently need to ingest data files from users, third-party partners, or automated IoT devices (e.g., daily sales CSVs, inventory updates, logs, or invoices).

### Why Traditional Synchronous Systems Fail:
1. **HTTP Request Timeouts:** If a user uploads a large CSV file directly to a web server and waits for the server to parse thousands of rows, the HTTP connection frequently times out (usually after 30–60 seconds).
2. **Resource Exhaustion during Spikes:** If 500 clients upload files simultaneously (e.g., at midnight for daily reconciliation), the web server runs out of memory/CPU and crashes.
3. **Data Loss on Failures:** If the database or processing service experiences a momentary network blip while a file is being parsed, the entire upload fails and the file is lost.

### The Solution: Asynchronous Event-Driven Ingestion
Instead of processing files synchronously while the user waits:
1. The user drops the raw file into **Amazon S3** (fast, scalable storage).
2. S3 notifies **Amazon SQS** (a message queue that acts as a buffer and shock absorber).
3. **AWS Lambda** pulls messages from the queue at its own pace, parses the file, calculates statistics, and saves the output report into a separate `processed/` bucket.
4. Bad or corrupted files are automatically isolated into a **Dead-Letter Queue (DLQ)** without breaking the rest of the pipeline.
5. Everything is provisioned automatically with **Terraform (IaC)** and deployed via a **CI/CD pipeline**.

---

## 2. End-to-End Architecture Flow

```mermaid
flowchart LR
    User([Client / User]) -->|1. Uploads CSV| S3Ingest[(S3 Ingest Bucket)]
    S3Ingest -->|2. S3 Notification| SQS[Amazon SQS Queue]
    SQS -->|3. Trigger batch| Lambda[AWS Lambda Processor]
    Lambda -->|4a. Write report| S3Processed[(S3 Processed Bucket)]
    Lambda -->|4b. Emit logs| CloudWatch[CloudWatch & CloudTrail]
    SQS -.->|Failed 3x| DLQ[(Dead-Letter Queue)]
    DLQ -.->|Alert| CWAlarm[CloudWatch Alarm]
```

---

## 3. What Each AWS Component Does

| Component | Service | Role in this Project |
| :--- | :--- | :--- |
| **Ingestion Storage** | `Amazon S3` (Ingest Bucket) | Acts as the landing zone where raw files (e.g. `sales.csv`) are uploaded. |
| **Decoupling Buffer** | `Amazon SQS` | Receives event notifications from S3. Queues up files so Lambda is never overwhelmed during peak traffic bursts. |
| **Fault Tolerance** | `Amazon SQS (DLQ)` | Isolates corrupted/unparseable files after 3 failed retries for investigation. |
| **Compute Engine** | `AWS Lambda (Python)` | Stateless function that downloads the CSV from S3, parses records, calculates totals, and outputs JSON. |
| **Processed Storage** | `Amazon S3` (Processed Bucket) | Stores final aggregated JSON reports (e.g. `summary-sales.json`). |
| **Status Web UI** | `Amazon S3` (Website Hosting) | Hosts a static status dashboard displaying platform health and pipeline flow. |
| **Observability** | `CloudWatch & CloudTrail` | CloudWatch collects Lambda execution logs & DLQ alarms; CloudTrail records security audit events. |
| **Networking** | `Amazon VPC` | Isolated virtual network with subnets and security groups. |
| **Infrastructure as Code**| `Terraform` | Modular HCL code to declare, plan, and provision all AWS resources consistently. |
| **Automation** | `GitHub Actions / Bitbucket` | Automated CI/CD pipeline that tests, plans, and applies Terraform on every code push. |

---

## 4. How Data Moves Through the System

### Step 1: Input Data (`sample-sales.csv`)
A user drops a CSV file into the Ingest S3 bucket:
```csv
transaction_id,product,quantity,unit_price
TXN-1001,Cloud-Server-Tier-1,3,45.00
TXN-1002,Storage-Block-500GB,2,25.00
TXN-1003,Load-Balancer-Addon,1,15.00
```

### Step 2: S3 Event $\rightarrow$ SQS Message
S3 automatically generates an event message and pushes it into SQS:
```json
{
  "Records": [
    {
      "s3": {
        "bucket": { "name": "aws-file-pipeline-ingest-dev-xxxx" },
        "object": { "key": "sales-2026-08-13.csv" }
      }
    }
  ]
}
```

### Step 3: Lambda Processing
Lambda extracts the bucket name and file key from the SQS event, reads the file rows, computes revenue, and creates a clean summary report.

### Step 4: Output Data (`processed/summary-sales-2026-08-13.json`)
The processed report is saved to the Processed S3 bucket:
```json
{
  "source_file": "sales-2026-08-13.csv",
  "total_rows": 3,
  "total_revenue_usd": 200.00,
  "items_breakdown": {
    "Cloud-Server-Tier-1": 3,
    "Storage-Block-500GB": 2,
    "Load-Balancer-Addon": 1
  },
  "status": "SUCCESS"
}
```

---

## 5. Implementation Roadmap (How We Will Build It)

We will build the project step-by-step in logical order:

```text
1. Storage Module (terraform/modules/storage/)
   └─ Declare S3 Ingest, Processed, and Static Web buckets

2. Messaging Module (terraform/modules/messaging/)
   └─ Declare SQS Queue, Dead-Letter Queue (DLQ), and S3 Event Notification policy

3. Compute Module (terraform/modules/compute/)
   └─ Write Lambda Python code (src/lambda_processor.py) + IAM execution roles & SQS trigger

4. Networking & Monitoring Modules (terraform/modules/networking/ & monitoring/)
   └─ Declare VPC, Subnets, CloudWatch Log Groups, DLQ Alarms, and CloudTrail

5. Root Environment Wiring (terraform/environments/dev/)
   └─ Wire all sub-modules together with variables and outputs

6. CI/CD Pipeline (.github/workflows/terraform-ci-cd.yml)
   └─ Automate terraform lint, plan, and apply on git push
```
