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
wait_event(){
  for attempt in $(seq 1 60); do
    if curl -fsSG localhost:13100/loki/api/v1/query_range --data-urlencode 'query={job="alerts"}' --data-urlencode "start=$start" | grep -q "SiteDown $1"; then
      echo "SiteDown $1"
      return 0
    fi
    sleep 2
  done
  return 1
}
start=$(date +%s%N)
trap 'docker compose start target' EXIT
docker compose stop target
wait_event firing
curl -fsS localhost:19093/api/v2/alerts | grep -q SiteDown
docker compose start target
trap - EXIT
wait_event resolved
