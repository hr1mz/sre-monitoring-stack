set -eu
python3 - <<'PY'
from probe import stream
assert stream({"commonLabels":{"alertname":"test"},"status":"resolved"})["streams"][0]["values"][0][1] == "test resolved"
PY
docker compose exec -T prometheus promtool check config /etc/prometheus/prometheus.yml
curl --retry 20 --retry-delay 2 --retry-connrefused -fsS localhost:13100/ready
if docker compose ps --services --status running |grep -q grafana; then
  curl --retry 20 --retry-delay 2 --retry-connrefused -fsS localhost:13000/api/health
fi
trap 'docker compose start target' EXIT
docker compose stop target
for attempt in $(seq 1 50); do
  if curl -fsS localhost:19093/api/v2/alerts | grep -q SiteDown &&
    curl -fsSG localhost:13100/loki/api/v1/query_range --data-urlencode 'query={job="alerts"}' |grep -q 'SiteDown firing'; then
    echo "Alert delivered"
    exit 0
  fi
  sleep 2
done
exit 1
