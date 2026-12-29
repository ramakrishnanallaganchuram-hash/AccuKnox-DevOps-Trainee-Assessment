#!/bin/bash

set -euo pipefail

# Application configuration
APP_URL="${APP_URL:-https://wisecow.local/}"
TLS_CERT="${TLS_CERT:-$HOME/wisecow-tls/tls.crt}"
APP_IP="${APP_IP:-$(minikube ip)}"
TIMEOUT="${TIMEOUT:-10}"

LOG_FILE="$(dirname "$0")/application-health.log"

# Send HTTPS request and collect response details
if RESPONSE=$(curl --silent --show-error \
    --noproxy '*' \
    --max-time "$TIMEOUT" \
    --cacert "$TLS_CERT" \
    --resolve "wisecow.local:443:$APP_IP" \
    --output /dev/null \
    --write-out "%{http_code} %{time_total}" \
    "$APP_URL" 2>&1); then

    read -r HTTP_CODE RESPONSE_TIME <<< "$RESPONSE"

    if [[ "$HTTP_CODE" =~ ^2[0-9][0-9]$ ]]; then
        STATUS="UP"
        MESSAGE="Application is responding successfully"
        EXIT_CODE=0
    else
        STATUS="DOWN"
        MESSAGE="Unexpected HTTP status code"
        EXIT_CODE=1
    fi

else
    STATUS="DOWN"
    HTTP_CODE="Unavailable"
    RESPONSE_TIME="Unavailable"
    MESSAGE="$RESPONSE"
    EXIT_CODE=1
fi

# Display and save application health report
{
    echo "========================================"
    echo "      APPLICATION HEALTH CHECKER"
    echo "========================================"
    echo "Timestamp: $(date)"
    echo "Application URL: $APP_URL"
    echo "Application IP: $APP_IP"
    echo "HTTP Status Code: $HTTP_CODE"
    echo "Response Time: $RESPONSE_TIME"
    echo "Application Status: $STATUS"
    echo "Message: $MESSAGE"
    echo "========================================"
    echo
} | tee -a "$LOG_FILE"

exit "$EXIT_CODE"
