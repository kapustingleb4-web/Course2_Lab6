UPDATE incidents
SET title = coalesce(nullif(:title, ''), title),
    asset = :asset, description = :details,
    category_id = :category, severity_id = :level, status_id = :status
WHERE id = :id
RETURNING id;
