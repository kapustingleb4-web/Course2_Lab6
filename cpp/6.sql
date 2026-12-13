SELECT a.logged_at, coalesce(u.login, '—') AS login, a.action
FROM audit_log a
LEFT JOIN users u ON u.id = a.user_id
ORDER BY a.logged_at DESC, a.id DESC
LIMIT 5;
