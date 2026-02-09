import os, json, time, datetime
import boto3

logs = boto3.client("logs")
ssm = boto3.client("ssm")
secrets = boto3.client("secretsmanager")
s3 = boto3.client("s3")
sns = boto3.client("sns")
bedrock = boto3.client("bedrock-runtime")

REPORT_BUCKET = os.environ["REPORT_BUCKET"]
APP_LOG_GROUP = os.environ["APP_LOG_GROUP"]
WAF_LOG_GROUP = os.environ["WAF_LOG_GROUP"]
SECRET_ID = os.environ["SECRET_ID"]
SSM_PARAM_PATH = os.environ["SSM_PARAM_PATH"]
MODEL_ID = os.environ["BEDROCK_MODEL_ID"]
SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]

def run_insights_query(log_group: str, query: str, start_ts: int, end_ts: int, limit=100):
    qid = logs.start_query(
        logGroupName=log_group,
        startTime=start_ts,
        endTime=end_ts,
        queryString=query,
        limit=limit
    )["queryId"]

    # Poll until complete
    for _ in range(20):
        resp = logs.get_query_results(queryId=qid)
        status = resp.get("status")
        if status in ("Complete", "Failed", "Cancelled", "Timeout"):
            return {"status": status, "results": resp.get("results", [])}
        time.sleep(1.0)

    return {"status": "Timeout", "results": []}

def get_params_by_path(path: str):
    out = {}
    next_token = None
    while True:
        kwargs = {"Path": path, "Recursive": True, "WithDecryption": True}
        if next_token:
            kwargs["NextToken"] = next_token
        resp = ssm.get_parameters_by_path(**kwargs)
        for p in resp.get("Parameters", []):
            out[p["Name"]] = p["Value"]
        next_token = resp.get("NextToken")
        if not next_token:
            break
    return out

def get_secret(secret_id: str):
    s = secrets.get_secret_value(SecretId=secret_id)["SecretString"]
    return json.loads(s)

def bedrock_generate(report_prompt: str):
    # NOTE: Body format varies by model family. Students must adapt for their chosen model.
    # Keep this as a “framework” exercise: they must make it work for the model they select.
    body = json.dumps({
        "inputText": report_prompt,
        "textGenerationConfig": {
            "maxTokenCount": 2000,
            "temperature": 0.2,
            "topP": 0.9
        }
    })
    resp = bedrock.invoke_model(
        modelId=MODEL_ID,
        contentType="application/json",
        accept="application/json",
        body=body
    )
    payload = json.loads(resp["body"].read())
    # Many models return different keys; students normalize here:
    return json.dumps(payload, indent=2)

def lambda_handler(event, context):
    now = int(time.time())
    end_ts = now
    start_ts = now - 15 * 60  # 15 min “fast report” window