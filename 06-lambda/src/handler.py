"""Minimal Lambda handler that works both for direct invoke and API Gateway proxy events."""

import json
import os


def handler(event, context):
    # API Gateway proxy events carry query params; direct invokes carry the payload itself.
    params = event.get("queryStringParameters") or {}
    name = params.get("name") or event.get("name") or "world"

    body = {
        "message": f"Xin chào, {name}!",
        "stage": os.environ.get("STAGE", "unknown"),
        "request_id": context.aws_request_id,
    }
    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body, ensure_ascii=False),
    }
