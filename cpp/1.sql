SELECT i.id, i.title, c.name AS category, s.name AS status
FROM incidents i
JOIN categories c ON c.id = i.category_id
JOIN statuses s ON s.id = i.status_id
ORDER BY i.id;
