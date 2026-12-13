DELETE FROM incidents
WHERE id = :id
RETURNING id;
