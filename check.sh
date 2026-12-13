#!/usr/bin/env bash
# Сторож journalform.ru: проверяет сайт и API, при смене состояния пишет владельцу в Telegram.
# Состояние (up / down) хранится в status.txt: сообщение приходит один раз при падении и один раз при восстановлении.
set -euo pipefail

URLS=(
  "https://journalform.ru/"
  "https://journalform.ru/api/public/max/config"
)
STATE_FILE="status.txt"
NOW_MSK="$(TZ=Europe/Moscow date '+%d.%m.%Y %H:%M')"

: "${TELEGRAM_BOT_TOKEN:?Нет секрета TELEGRAM_BOT_TOKEN}"
: "${TELEGRAM_CHAT_ID:?Нет секрета TELEGRAM_CHAT_ID}"

# Ответ Telegram печатается целиком: в нём причина отказа (например, «chat not found»), токена там нет.
send() {
  local reply
  reply="$(curl -sS --max-time 20 "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=$1")" || { echo "Telegram не ответил" >&2; return 1; }
  if [[ "$reply" != *'"ok":true'* ]]; then
    echo "Telegram отказал: $reply" >&2
    echo "Проверьте: в боте-стороже нажат «Старт», TELEGRAM_CHAT_ID - ваш Id из @userinfobot, токен скопирован целиком." >&2
    return 1
  fi
}

# Пустая строка - всё отвечает; иначе список того, что не отвечает.
check_all() {
  local failed=""
  for url in "${URLS[@]}"; do
    code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$url" || true)"
    if [[ ! "$code" =~ ^(2|3) ]]; then
      failed+="${url} → ${code:-нет ответа}"$'\n'
    fi
  done
  printf '%s' "$failed"
}

failed="$(check_all)"
if [[ -n "$failed" ]]; then
  # Повтор через минуту: короткий сбой сети не должен будить владельца.
  sleep 60
  failed="$(check_all)"
fi

previous="$(head -n1 "$STATE_FILE" 2>/dev/null || echo up)"
since="$(sed -n 2p "$STATE_FILE" 2>/dev/null || true)"

if [[ "${TEST:-false}" == "true" ]]; then
  if [[ -n "$failed" ]]; then send "🧪 Проверка сторожа: сайт сейчас НЕ отвечает."$'\n'"$failed"
  else send "🧪 Проверка сторожа: всё в порядке, journalform.ru отвечает ($NOW_MSK МСК). Если сайт ляжет, сообщение придёт сюда."; fi
fi

if [[ -n "$failed" && "$previous" != "down" ]]; then
  send "🔴 journalform.ru не отвечает ($NOW_MSK МСК)"$'\n\n'"$failed"$'\n'"Проверьте сервер и оплату хостинга. Когда сайт поднимется, придёт сообщение."
  printf 'down\n%s\n' "$NOW_MSK" > "$STATE_FILE"
elif [[ -z "$failed" && "$previous" == "down" ]]; then
  send "🟢 journalform.ru снова работает ($NOW_MSK МСК). Не отвечал с ${since:-неизвестно}."
  printf 'up\n' > "$STATE_FILE"
fi

if [[ -n "$failed" ]]; then echo "Не отвечает:"; echo "$failed"; else echo "Всё отвечает"; fi
