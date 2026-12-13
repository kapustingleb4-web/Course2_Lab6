SELECT asset, count(*) AS total
FROM incidents
WHERE asset <> ''
GROUP BY asset
HAVING count(*) > 1
ORDER BY total DESC, asset;
