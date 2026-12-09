-- name: GetCartByUser :one
SELECT * FROM carts WHERE user_id = $1;

-- name: GetOrCreateCart :one
INSERT INTO carts (user_id, branch_id) VALUES ($1, $2)
ON CONFLICT (user_id) DO UPDATE SET user_id = EXCLUDED.user_id
RETURNING *;

-- name: DeleteCart :exec
DELETE FROM carts WHERE id = $1;
