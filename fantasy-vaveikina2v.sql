/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Анастасия Вавейкина
 * Дата: 13.03.2026
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:
-- Напишите ваш запрос здесь
SELECT 
COUNT(id) AS all_player, -- Общее количество игроков, зарегистрированных в игре
SUM(payer) AS all_payer, -- Количество платящих игроков
SUM(payer)::float / COUNT(id) AS payer_part -- Доля платящих игроков от общего количества пользователей, зарегистрированных в игре
FROM fantasy.users;

-- 1.2. Доля платящих пользователей в разрезе расы персонажа:
-- Напишите ваш запрос здесь
SELECT r.race AS race_player, -- Раса персонажа
SUM(payer) AS payer_player, -- Количество платящих игроков 
COUNT(id) AS all_player, -- Общее количество игроков
SUM(payer)::float / COUNT(id) AS payer_part -- Доля платящих
FROM fantasy.users u
JOIN fantasy.race r USING(race_id) -- Присоединяем таблицу с названием рас
GROUP BY r.race; -- Группируем результаты по расам

-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
-- Напишите ваш запрос здесь
SELECT 
COUNT(transaction_id) AS count_payment, -- Общее количество покупок
SUM(amount) AS sum_payment, -- Суммарная стоимость всех покупок
MIN(amount) AS min_payment, -- Минимальная стоимость покупки
MAX(amount) AS max_payment, -- Максимальная стоимость покупки
AVG(amount) AS avg_payment, -- Среднее значение стоимости покупки
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY amount) AS med_payment, -- Медиана стоимости покупки
STDDEV(amount) AS stand_payment -- Стандартное отклонение стоимости покупки
FROM fantasy.events;

-- 2.2: Аномальные нулевые покупки:
-- Напишите ваш запрос здесь
SELECT 
    COUNT(CASE WHEN amount = 0 THEN 1 END) AS payment_0, -- Количество покупок за 0 стоимость
    COUNT(CASE WHEN amount = 0 THEN 1 END)::float / COUNT(transaction_id) AS part_with_0 -- Доля покупок за 0 стоимость от общего числа
FROM fantasy.events;

-- 2.3: Популярные эпические предметы:
-- Напишите ваш запрос здесь
SELECT 
    i.game_items AS name_item, -- Название легендарного предмета
    COUNT(e.transaction_id) AS count_all_tr, -- Общее кол-во продаж в абсолютном значении
    COUNT(e.transaction_id)::float / 
        (SELECT COUNT(*) FROM fantasy.events WHERE amount != 0) AS sales_part, -- Доля продаж в относительном значении
    COUNT(DISTINCT e.id)::float / 
        (SELECT COUNT(DISTINCT id) FROM fantasy.events WHERE amount != 0) AS buyers_part -- Доля игроков, которые хотя бы раз купили этот предмет, от общего числа пользователей
FROM fantasy.events e
JOIN fantasy.items i USING(item_code) -- Присоединяем таблицу с названиями легендарных предметов
WHERE e.amount != 0 -- Проверка на отсутствие продаж за 0 стоимость
GROUP BY i.game_items
ORDER BY count_all_tr DESC; -- Сортировка по количеству предметов от большего к меньшему

-- Часть 2. Решение ad hoc-задачи
-- Задача: Зависимость активности игроков от расы персонажа:
-- Напишите ваш запрос здесь

-- 1: Считаем общее количество зарегистрированных игроков в разрезе расы
WITH registered AS (
    SELECT 
        r.race, -- Название расы
        COUNT(u.id) AS all_players -- Общее количество зарегистрированных игроков по этой расе
    FROM fantasy.users u
    JOIN fantasy.race r USING(race_id)
    GROUP BY r.race
),

-- 2: Считаем статистику покупок на уровне каждого отдельного игрока в разрезе расы
buyers AS (
    SELECT 
        r.race, 
        e.id, 
        MAX(u.payer) AS payer,
        COUNT(e.transaction_id) AS purchases, -- Общее количество покупок данного игрока
        SUM(e.amount) AS total_spent -- Суммарная стоимость всех покупок данного игрока
    FROM fantasy.events e
    JOIN fantasy.users u USING(id)
    JOIN fantasy.race r USING(race_id)
    WHERE e.amount != 0  -- Исключаем покупки с нулевой стоимостью
    GROUP BY r.race, e.id
)

-- Итоговый запрос: собираем всё по расам
SELECT 
    reg.race, -- Раса персонажа
    reg.all_players, -- Все зарегистрированные игроки данной расы
    COUNT(b.id) AS buying_players, -- Количество игроков, совершивших покупки
    COUNT(b.id)::float / reg.all_players AS buying_part, -- Доля игроков с покупками от всех зарегистрированных
    SUM(b.payer)::float / COUNT(b.id) AS payer_part, -- Доля платящих среди игроков, совершивших покупки
    AVG(b.purchases) AS avg_purchases_per_player, -- Среднее количество покупок на одного игрока
    SUM(b.total_spent)::float / SUM(b.purchases) AS avg_purchase_cost, -- Средняя стоимость одной покупки: общее среднее
    AVG(b.total_spent) AS avg_total_spent -- Средняя суммарная стоимость всех покупок на одного игрока
FROM registered reg
JOIN buyers b ON reg.race = b.race
GROUP BY reg.race, reg.all_players
ORDER BY reg.race;

