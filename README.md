# Linux Server Full Audit

## Описание

Полный аудит Linux-сервера с текстовым отчетом. Скрипт проверяет 18 разделов системы и выводит цветной отчет с маркерами `[OK]` / `[WARN]` / `[CRITICAL]` / `[INFO]`.

## Поддерживаемые ОС

- Ubuntu / Debian
- CentOS / RHEL / Fedora
- AlmaLinux / Rocky Linux

## Быстрый старт

```bash
bash linux-server-audit.sh
```

Для полного доступа к системной информации:
```bash
sudo bash linux-server-audit.sh
```

## Что проверяется (18 разделов)

| # | Раздел | Что проверяется |
|---|---------|-------------------|
| 1 | Общая информация | ОС, ядро, архитектура, uptime, виртуализация, cloud |
| 2 | Аппаратные ресурсы | CPU, RAM, Swap, диски, I/O, inode |
| 3 | Сетевые настройки | IP, шлюз, DNS, порты, firewall, соединения |
| 4 | Пользователи и безопасность | UID=0, sudo, lastlog, failed logins, SELinux/AppArmor |
| 5 | Сервисы и процессы | systemd, критичные сервисы, zombie |
| 6 | SSH конфигурация | Port, RootLogin, PasswordAuth, PubkeyAuth, MaxAuthTries |
| 7 | Обновления и пакеты | Security-патчи, перезагрузка |
| 8 | Диски и ФС | Разделы, LVM, RAID, S.M.A.R.T. |
| 9 | Логи и ошибки | journalctl, auth.log, dmesg, logrotate |
| 10 | Docker и контейнеры | Контейнеры, образы, volumes, rootless |
| 11 | Cron задачи | Системные, пользовательские, systemd timers |
| 12 | SSL/TLS сертификаты | Let's Encrypt, сроки, обновление |
| 13 | Безопасность | World-writable, SUID/SGID, fail2ban, автообновления |
| 14 | Сетевая безопасность | ip_forward, SYN cookies, rp_filter, ICMP |
| 15 | Backup и мониторинг | Инструменты, Zabbix, Prometheus, SNMP |
| 16-17 | Время и лока\u043Bь | NTP/chrony, ч\u0430совой п\u043Eяс, LANG |
| 18 | Итоговая сводка | CRITICAL / HIGH / MEDIUM / LOW рекомендации |

## Обозначения статусов

- `[OK]` — Значение в норме, действий не требует
- `[WARN]` — Обратите внимание, требует проверки
- `[CRITICAL]` — Критичная проблема, требует немедленного вмешательства
- `[INFO]` — Информацио\u043Dн\u043E\u0435 \u0441\u043E\u043E\u0431\u0449\u0435\u043D\u0438\u0435

## Файлы

| Файл | Описание |
|-------|-----------|
| `linux-server-audit.sh` | Скрипт аудита |
| `Audit_Documentation.docx` | Документация по выводу и значениям |

## Пример запуска

```bash
# Запуск аудита
bash linux-server-audit.sh

# Р\u0435\u0437\u0443\u043B\u044C\u0442\u0430\u0442 с\u043E\u0445\u0440\u0430\u043D\u044F\u0435\u0442\u0441\u044F в /tmp/server_audit_<hostname>_<timestamp>.txt
```

## Л\u0438\u0446\u0435\u043D\u0437\u0438\u044F

MIT
