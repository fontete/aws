#!/usr/bin/env bash
# Resource names shared by deploy / seed / run / cleanup. Source after lib/common.sh.
readonly PREFIX=crm-erp
readonly T_ORDERS=$PREFIX-orders
readonly T_INVENTORY=$PREFIX-inventory
readonly T_CUSTOMERS=$PREFIX-customers
readonly BUS=$PREFIX-bus
readonly Q_ERP=$PREFIX-erp-inventory
readonly ROLE=$PREFIX-lambda-role
readonly FN_API=$PREFIX-order-api
readonly FN_ERP=$PREFIX-erp-inventory
readonly FN_STATUS=$PREFIX-order-status
readonly FN_CRM=$PREFIX-crm-customer
readonly API_NAME=$PREFIX-api
readonly API_STAGE=v1

api_id() {
  aws apigateway get-rest-apis --query "items[?name=='$API_NAME'].id | [0]" --output text
}

api_url() {
  local id
  id=$(api_id)
  [[ "$id" == "None" ]] && fail "Chưa deploy API. Chạy ./deploy.sh"
  echo "http://$id.execute-api.localhost.localstack.cloud:4566/$API_STAGE"
}
