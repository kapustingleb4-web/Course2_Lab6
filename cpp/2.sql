SELECT i.id, i.title, i.asset
FROM incidents i
JOIN statuses s ON s.id = i.status_id
JOIN severities v ON v.id = i.severity_id
WHERE s.is_open AND v.name = 'Критический'
ORDER BY i.id;
