import json
import csv
import io
import logging
import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)
s3 = boto3.client('s3')

PROCESSED_BUCKET = "file-pipeline-processed-bucket"

def lambda_handler(event, context):
    logger.info("Received event:")
    logger.info(json.dumps(event))

    for sqs_record in event.get('Records', []):
        body_raw = sqs_record.get('body', '{}')
        logger.info(f"Raw SQS Body: {body_raw}")
        
        try:
            body = json.loads(body_raw)
        except Exception:
            logger.warning("SQS body is not valid JSON, skipping.")
            continue
        
        # Check if S3 records exist in the body
        s3_records = body.get('Records', [])
        if not s3_records:
            logger.info("No S3 records found in this SQS message (possibly an S3 TestEvent or manual test).")
            continue

        for s3_record in s3_records:
            bucket_name = s3_record['s3']['bucket']['name']
            file_key = s3_record['s3']['object']['key']
            
            logger.info(f"--> Found file to process: s3://{bucket_name}/{file_key}")

            # 1. Download CSV from S3
            response = s3.get_object(Bucket=bucket_name, Key=file_key)
            csv_text = response['Body'].read().decode('utf-8')

            # 2. Parse CSV
            reader = csv.DictReader(io.StringIO(csv_text))
            total_revenue = 0.0
            total_items = 0

            for row in reader:
                qty = int(row.get('quantity', 1))
                price = float(row.get('unit_price', 0.0))
                total_revenue += qty * price
                total_items += qty

            # 3. Create Summary JSON Report
            report = {
                "source_file": file_key,
                "total_items_sold": total_items,
                "total_revenue_usd": round(total_revenue, 2),
                "status": "PROCESSED_SUCCESSFULLY"
            }

            # 4. Save to Processed S3 Bucket
            output_key = f"processed/summary-{file_key}.json"
            logger.info(f"--> Writing output to: s3://{PROCESSED_BUCKET}/{output_key}")
            
            s3.put_object(
                Bucket=PROCESSED_BUCKET,
                Key=output_key,
                Body=json.dumps(report, indent=2),
                ContentType="application/json"
            )
            logger.info("--> Output successfully saved to S3!")

    return {"statusCode": 200, "body": "Finished"}
