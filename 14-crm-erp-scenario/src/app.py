"""CRM-ERP order scenario: four small services wired together by EventBridge.

order_api      REST API  POST /orders, GET /orders/{id}       -> emits OrderPlaced
erp_inventory  SQS       reserves stock atomically             -> emits InventoryReserved | OutOfStock
order_status   EventBrg  PENDING -> CONFIRMED | REJECTED       -> emits OrderConfirmed
crm_customer   EventBrg  updates the customer's purchase stats
"""

import json
import os
import uuid
from datetime import datetime, timezone
from decimal import Decimal

import boto3
from botocore.exceptions import ClientError

ORDERS_TABLE = os.environ["ORDERS_TABLE"]
INVENTORY_TABLE = os.environ["INVENTORY_TABLE"]
CUSTOMERS_TABLE = os.environ["CUSTOMERS_TABLE"]
EVENT_BUS = os.environ["EVENT_BUS"]

MAX_ITEMS_PER_ORDER = 20
MAX_QTY_PER_ITEM = 100

dynamodb = boto3.resource("dynamodb")
ddb_client = boto3.client("dynamodb")
events = boto3.client("events")

orders = dynamodb.Table(ORDERS_TABLE)
inventory = dynamodb.Table(INVENTORY_TABLE)
customers = dynamodb.Table(CUSTOMERS_TABLE)


# --- shared helpers ---------------------------------------------------------

def _now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def _json_default(value):
    if isinstance(value, Decimal):
        return int(value) if value == value.to_integral_value() else float(value)
    raise TypeError(f"not serializable: {type(value)}")


def _emit(source, detail_type, detail):
    result = events.put_events(Entries=[{
        "EventBusName": EVENT_BUS,
        "Source": source,
        "DetailType": detail_type,
        "Detail": json.dumps(detail, default=_json_default),
    }])
    if result.get("FailedEntryCount"):
        raise RuntimeError(f"put_events failed: {result['Entries']}")
    print(json.dumps({"emitted": detail_type, "order_id": detail.get("order_id")}))


def _response(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body, default=_json_default, ensure_ascii=False),
    }


# --- order_api: the app the sales staff / customer uses ---------------------

class ValidationError(Exception):
    pass


def _parse_order(raw_body):
    try:
        body = json.loads(raw_body or "{}")
    except json.JSONDecodeError as exc:
        raise ValidationError("body phải là JSON") from exc

    customer_id = body.get("customer_id")
    items = body.get("items")
    if not isinstance(customer_id, str) or not customer_id:
        raise ValidationError("customer_id bắt buộc")
    if not isinstance(items, list) or not 0 < len(items) <= MAX_ITEMS_PER_ORDER:
        raise ValidationError(f"items phải có 1..{MAX_ITEMS_PER_ORDER} dòng")

    parsed = []
    for item in items:
        sku, qty = item.get("sku"), item.get("qty")
        if not isinstance(sku, str) or not isinstance(qty, int) or not 0 < qty <= MAX_QTY_PER_ITEM:
            raise ValidationError(f"dòng hàng không hợp lệ: {item}")
        parsed.append({"sku": sku, "qty": qty})
    return customer_id, parsed


def _price_items(items):
    """Look up the ERP price for every line; prices never come from the client."""
    priced = []
    for item in items:
        product = inventory.get_item(Key={"sku": item["sku"]}).get("Item")
        if not product:
            raise ValidationError(f"không có mã hàng {item['sku']}")
        priced.append({**item, "name": product["name"], "unit_price": product["price"]})
    return priced


def _create_order(event):
    customer_id, items = _parse_order(event.get("body"))
    if "Item" not in customers.get_item(Key={"customer_id": customer_id}):
        raise ValidationError(f"không có khách hàng {customer_id}")

    priced = _price_items(items)
    total = sum(line["unit_price"] * line["qty"] for line in priced)
    now = _now()
    order = {
        "order_id": f"ORD-{uuid.uuid4().hex[:8].upper()}",
        "customer_id": customer_id,
        "items": priced,
        "total": total,
        "status": "PENDING",
        "history": [{"status": "PENDING", "at": now}],
        "created_at": now,
    }
    orders.put_item(Item=order)
    _emit("app.orders", "OrderPlaced", {
        "order_id": order["order_id"], "customer_id": customer_id, "items": priced, "total": total,
    })
    return _response(201, {"order_id": order["order_id"], "status": "PENDING", "total": total})


def _route(event):
    """Method and path from either a REST API (v1) or an HTTP API (v2) proxy event."""
    if "httpMethod" in event:
        return event["httpMethod"], event.get("path", "")
    return event["requestContext"]["http"]["method"], event.get("rawPath", "")


def order_api(event, context):
    method, path = _route(event)
    parts = [p for p in path.split("/") if p]

    try:
        if method == "POST" and parts == ["orders"]:
            return _create_order(event)
        if method == "GET" and len(parts) == 2 and parts[0] == "orders":
            order = orders.get_item(Key={"order_id": parts[1]}).get("Item")
            return _response(200, order) if order else _response(404, {"error": "không tìm thấy đơn"})
        return _response(404, {"error": f"không có route {method} {path}"})
    except ValidationError as exc:
        return _response(400, {"error": str(exc)})


# --- erp_inventory: ERP warehouse service, consumes OrderPlaced from SQS ------

def _reserve_stock(order_id, items):
    """Decrement every line and mark the order reserved, all or nothing.

    The marker on the order makes a redelivered SQS message a no-op instead of
    reserving the same stock twice.
    """
    actions = [{
        "Update": {
            "TableName": INVENTORY_TABLE,
            "Key": {"sku": {"S": line["sku"]}},
            "UpdateExpression": "SET stock = stock - :q",
            "ConditionExpression": "stock >= :q",
            "ExpressionAttributeValues": {":q": {"N": str(line["qty"])}},
        }
    } for line in items]
    actions.append({
        "Update": {
            "TableName": ORDERS_TABLE,
            "Key": {"order_id": {"S": order_id}},
            "UpdateExpression": "SET stock_reserved = :t",
            "ConditionExpression": "attribute_not_exists(stock_reserved)",
            "ExpressionAttributeValues": {":t": {"BOOL": True}},
        }
    })
    ddb_client.transact_write_items(TransactItems=actions)


def _handle_order_placed(detail):
    order_id, items = detail["order_id"], detail["items"]
    try:
        _reserve_stock(order_id, items)
    except ClientError as exc:
        if exc.response["Error"]["Code"] != "TransactionCanceledException":
            raise
        reasons = [r.get("Code") for r in exc.response.get("CancellationReasons", [])]
        if reasons and reasons[-1] == "ConditionalCheckFailed":
            print(json.dumps({"skip": "already reserved", "order_id": order_id}))
            return
        short = [line["sku"] for line, code in zip(items, reasons) if code == "ConditionalCheckFailed"]
        _emit("erp.inventory", "OutOfStock", {**detail, "reason": f"hết hàng: {', '.join(short)}"})
        return
    _emit("erp.inventory", "InventoryReserved", detail)


def erp_inventory(event, context):
    for record in event["Records"]:
        envelope = json.loads(record["body"])  # EventBridge event delivered via SQS
        _handle_order_placed(envelope["detail"])


# --- order_status: moves the order through its lifecycle ---------------------

def _set_status(order_id, status, note=None):
    entry = {"status": status, "at": _now(), **({"note": note} if note else {})}
    try:
        orders.update_item(
            Key={"order_id": order_id},
            UpdateExpression="SET #s = :s, history = list_append(history, :h)",
            ConditionExpression="#s = :pending",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":s": status, ":h": [entry], ":pending": "PENDING"},
        )
    except ClientError as exc:
        if exc.response["Error"]["Code"] == "ConditionalCheckFailedException":
            print(json.dumps({"skip": "not pending", "order_id": order_id}))
            return False
        raise
    return True


def order_status(event, context):
    detail, kind = event["detail"], event["detail-type"]
    if kind == "InventoryReserved":
        if _set_status(detail["order_id"], "CONFIRMED"):
            _emit("app.orders", "OrderConfirmed", {
                "order_id": detail["order_id"], "customer_id": detail["customer_id"], "total": detail["total"],
            })
    elif kind == "OutOfStock":
        _set_status(detail["order_id"], "REJECTED", detail.get("reason"))


# --- crm_customer: CRM keeps purchase stats per customer ---------------------

def crm_customer(event, context):
    detail = event["detail"]
    try:
        customers.update_item(
            Key={"customer_id": detail["customer_id"]},
            UpdateExpression=(
                "ADD order_count :one, total_spent :total, processed_orders :ids "
                "SET last_order_id = :id, last_order_at = :at"
            ),
            ConditionExpression="NOT contains(processed_orders, :id)",
            ExpressionAttributeValues={
                ":one": 1,
                ":total": Decimal(str(detail["total"])),
                ":ids": {detail["order_id"]},
                ":id": detail["order_id"],
                ":at": _now(),
            },
        )
    except ClientError as exc:
        if exc.response["Error"]["Code"] != "ConditionalCheckFailedException":
            raise
        print(json.dumps({"skip": "already counted", "order_id": detail["order_id"]}))
