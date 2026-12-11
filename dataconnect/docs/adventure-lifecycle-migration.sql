-- Run the preflight queries before applying the Data Connect schema change.
-- Resolve duplicate places before adding the route/place unique constraint.
SELECT route_id, apple_place_id, COUNT(*) AS copies
FROM route_waypoints
GROUP BY route_id, apple_place_id
HAVING COUNT(*) > 1;

SELECT visibility, progress_status, COUNT(*) AS adventures
FROM adventures
GROUP BY visibility, progress_status
ORDER BY visibility, progress_status;

-- After the new column exists, backfill published rows. The schema default
-- supplies DRAFT to private legacy rows and all future inserts. Review private
-- legacy rows individually: visibility alone cannot prove whether they were
-- never published or were published and later made private.
UPDATE adventures
SET lifecycle_status = 'ACTIVE'
WHERE visibility = 'PUBLIC' AND lifecycle_status = 'DRAFT';

SELECT visibility, lifecycle_status, COUNT(*) AS adventures
FROM adventures
GROUP BY visibility, lifecycle_status
ORDER BY visibility, lifecycle_status;
