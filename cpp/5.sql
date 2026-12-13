SELECT u.login
FROM users u
WHERE NOT EXISTS (
    SELECT 1 FROM incidents i WHERE i.created_by = u.id
)
ORDER BY u.login;
