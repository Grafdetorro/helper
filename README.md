# Helper

Веб-панель для присмотра за Linux-сервером (telemt, ocserv, Caddy, HAProxy) с Telegram-ботом и ИИ-агентом. Всё ставится одним скриптом.

## Возможности

- проверка служб, диска, сертификатов и доступности, уведомления в Telegram;
- варианты исправления кнопками и журнал выполненных действий;
- процессор, память и диск в реальном времени, график за час;
- команды бота `/status`, `/restart_…`, `/help`;
- ИИ-агент: пишете боту обычным текстом, команду он выполняет только после подтверждения;
- сертификат Let's Encrypt из панели, с подключением после продления.

## Требования

- Debian или Ubuntu с systemd, root;
- Python 3.11 или новее (установщик проверяет), openssl;
- для Let's Encrypt: домен и свободный порт 80;
- для агента: OpenAI-совместимый API с поддержкой tools.

## Установка

```bash
git clone https://github.com/grafdetorro/helper.git
cd helper
sudo bash helper.sh
```

Скрипт спросит домен, порт (по умолчанию 4000) и пароль панели. Откройте `https://домен:порт`, затем в «Настройках» укажите токен бота, chat_id и параметры ИИ.

Обновление: `git pull && sudo bash helper.sh`.

Без терминала (Ansible, cloud-init) задайте ответы переменными: `sudo HELPER_INSTALL_DOMAIN=example.com HELPER_INSTALL_PORT=4000 HELPER_PASSWORD='длинный пароль' bash helper.sh`.

Сброс пароля: `sudo -u helper python3 /opt/helper/helper.py --passwd && sudo systemctl restart helper`.

## Безопасность

**Helper даёт возможность выполнять любые команды от root.** Подтверждение команды агента проверяет сама панель, поэтому взлом панели означает взлом сервера.

- Панель слушает `0.0.0.0`: ограничьте порт файрволом или используйте VPN.
- Задайте длинный уникальный пароль.
- Заведите для бота отдельный токен.
- Тексты запросов, результаты проверок и команд уходят в выбранный вами ИИ-сервис. Маскировка секретов может пропустить не всё.

## Удаление

```bash
sudo systemctl disable --now helper
sudo rm -rf /opt/helper /var/lib/helper /etc/systemd/system/helper.service \
  /etc/sudoers.d/helper /usr/local/sbin/helper-root \
  /etc/letsencrypt/renewal-hooks/deploy/helper-copy.sh
sudo userdel helper
sudo systemctl daemon-reload
```

## Разработка

Весь код живёт в одном файле `helper.sh`: установщик и пять Python-модулей во встроенных heredoc-блоках. Перед коммитом запускайте `./scripts/check.sh` (проверка bash и компиляция модулей, нужен Python 3.11+). То же делает GitHub Actions. История изменений: `CHANGELOG.md`, сообщения об уязвимостях: `SECURITY.md`.

## Лицензия

GPL-3.0-or-later, см. файл `LICENSE`. Программа распространяется без каких-либо гарантий.
