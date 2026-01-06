-- Для работы требуется установленный OpenResty/Lua с поддержкой cosocket
local http = require "resty.http"
local json = require "cjson"
local token = "8597242816:AAE-InRA0Tk1DoRRcG0TEvebL76-r0m5XB8"
local chatId = "ВАШ_CHAT_ID" -- Замените на ваш chat_id
local redirectUrl = "https://t.me/kt_vd_bot?start=_tgr_eZoHpr40ZGIy"

-- Функция для получения IP пользователя
function get_client_ip()
    local headers = ngx.req.get_headers()
    local ip = headers["X-Real-IP"] or headers["X-Forwarded-For"] or ngx.var.remote_addr
    return ip
end

-- Функция для получения информации о местоположении по IP
function get_location_info(ip)
    local httpc = http.new()
    local res, err = httpc:request_uri("https://ipapi.co/" .. ip .. "/json/", {
        method = "GET",
        ssl_verify = false
    })
    
    if not res then
        return {country_name = "Неизвестно", city = "Неизвестно"}
    end
    
    local location_data = json.decode(res.body)
    return {
        country_name = location_data.country_name or "Неизвестно",
        city = location_data.city or "Неизвестно"
    }
end

-- Функция для отправки сообщения в Telegram
function send_to_telegram(ip, location, user_agent)
    local message = string.format([[
🆔 Новый посетитель:
📍 IP: %s
🌍 Страна: %s
🏙️ Город: %s
🖥️ Устройство: %s
    ]], ip, location.country_name, location.city, user_agent)
    
    local httpc = http.new()
    local telegram_url = string.format("https://api.telegram.org/bot%s/sendMessage", token)
    
    local res, err = httpc:request_uri(telegram_url, {
        method = "POST",
        body = json.encode({
            chat_id = chatId,
            text = message,
            parse_mode = "HTML"
        }),
        headers = {
            ["Content-Type"] = "application/json"
        },
        ssl_verify = false
    })
    
    if not res then
        ngx.log(ngx.ERR, "Ошибка отправки в Telegram: ", err)
        return false
    end
    
    return true
end

-- Основная функция обработки запроса
function process_redirect()
    -- Получаем IP пользователя
    local user_ip = get_client_ip()
    
    -- Получаем User-Agent
    local user_agent = ngx.var.http_user_agent or "Неизвестно"
    
    -- Получаем информацию о местоположении
    local location_info = get_location_info(user_ip)
    
    -- Отправляем информацию в Telegram
    send_to_telegram(user_ip, location_info, user_agent)
    
    -- Отправляем редирект пользователю
    ngx.header["Content-Type"] = "text/html; charset=utf-8"
    
    local html_content = [[
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta http-equiv="refresh" content="0; url=]] .. redirectUrl .. [[">
    <title>Перенаправление</title>
</head>
<body>
    <div style="text-align: center; margin-top: 50px;">
        <h2>Перенаправление...</h2>
        <p>Пожалуйста, подождите, вас перенаправляют в Telegram.</p>
    </div>
</body>
</html>
    ]]
    
    ngx.print(html_content)
    ngx.exit(ngx.HTTP_OK)
end

-- Запуск основной функции
process_redirect()
