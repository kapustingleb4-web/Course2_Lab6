INSERT INTO incidents (title, asset, description, category_id,
                       severity_id, status_id, detected_at)
VALUES (:title, :asset, :details, :category, :level, :status, now())
RETURNING id;
