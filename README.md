# Сторож journalform.ru

Каждые 5 минут GitHub Actions проверяет https://journalform.ru/ и https://journalform.ru/api/public/max/config.
Если сайт не отвечает две проверки подряд, бот пишет владельцу в Telegram; когда сайт поднимется, пишет ещё раз.

Секреты репозитория (Settings → Secrets and variables → Actions):
- `TELEGRAM_BOT_TOKEN` — токен бота-сторожа из @BotFather;
- `TELEGRAM_CHAT_ID` — числовой номер владельца в Telegram (его показывает @userinfobot).

Пробное сообщение: Actions → «Сторож journalform.ru» → Run workflow.
Исходник живёт в папке `watchdog/` основного проекта.
