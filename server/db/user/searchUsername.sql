CREATE OR REPLACE FUNCTION search_users(q TEXT, lim INT DEFAULT 10)
RETURNS TABLE (
  id TEXT,
  firstname TEXT,
  lastname TEXT
)
LANGUAGE sql
STABLE
AS $$
  SELECT id, firstname, lastname
  FROM users
  WHERE fullname ILIKE '%' || q || '%'
  ORDER BY similarity(fullname, q) DESC
  LIMIT lim;
$$;