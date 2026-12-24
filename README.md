# Доступность HTTP и расследование инцидентов

Python receiver проверяет Nginx по каждому запросу метрик. Prometheus собирает site_ready раз в 3 секунды. После 6 секунд ошибки правило SiteDown отправляет событие в Alertmanager. Webhook возвращается в receiver, который пишет переходы firing и resolved в Loki. В Grafana автоматически подключаются оба источника. Стенд одноузловой, хранение телеметрии временное.

## Учебный инцидент

1. Откройте Grafana на http://127.0.0.1:13000 под admin с паролем из secret. В Explore → Metrics проверьте site_ready и up{job="probe"}.
2. Выполните docker compose stop target. Если up равен 1, а site_ready равен 0, работает сборщик, но не отвечает сайт. Подтвердите SiteDown на http://127.0.0.1:19093 и найдите в Explore → Logs поток {job="alerts"}.
3. Выполните docker compose start target. Убедитесь, что site_ready вернулся к 1 и в Loki появился SiteDown resolved. Для оценки доли успешных проверок используйте avg_over_time(site_ready[5m]). Пропуски метрик отслеживайте отдельно.

## Если мониторинг ослеп

При up=0 проверьте http://127.0.0.1:19090/targets и docker compose logs receiver. Если receiver остановлен, Alertmanager видит сбой, но запись в Loki через тот же receiver недоступна. Восстановите docker compose start receiver. При отсутствии логов проверьте curl localhost:13100/ready, затем журналы alerts и loki. Для реального дежурства нужен независимый канал уведомлений. Grafana запускается с UID 0 для чтения локального секрета 0600. В рабочем окружении выдайте доступ к секрету UID Grafana и снимите переопределение user.

## Быстрый запуск и проверка

Linux, Docker Compose v2, Bash, OpenSSL, curl и Python 3.

    umask 077
    test -s secret || openssl rand -hex 32 >secret
    docker compose config -q
    docker compose up -d --wait --build
    bash test.sh
    docker compose logs --tail 40
    docker compose down

Тесты запускайте в изолированном стенде. Не добавляйте secret в Git и не перезаписывайте его при обновлении. Для отката восстановите предыдущую версию из Git и повторите запуск с сохранёнными томами и секретом. GitHub Actions запускает тесты на push и pull request, для тега v* после проверки сохраняет архив образа приложения. Доставка ограничена артефактом без развёртывания на внешнем сервере.
