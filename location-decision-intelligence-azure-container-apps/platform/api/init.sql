CREATE TABLE IF NOT EXISTS portfolio_reports (
    id uuid PRIMARY KEY,
    product text NOT NULL CHECK (product IN ('micasa', 'minegocio', 'miinversion')),
    session_id uuid NOT NULL,
    payload jsonb NOT NULL
);
