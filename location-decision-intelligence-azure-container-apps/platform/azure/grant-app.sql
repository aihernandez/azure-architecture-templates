\set ON_ERROR_STOP on
\getenv role_password LDI_POSTGRES_APP_PASSWORD
\if :{?role_password}
\else
    DO $$ BEGIN
        RAISE EXCEPTION 'Set LDI_POSTGRES_APP_PASSWORD before running this script.';
    END $$;
\endif

BEGIN;
\ir ../api/init.sql

SELECT format('CREATE ROLE portfolio_app LOGIN PASSWORD %L', :'role_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'portfolio_app')
\gexec

GRANT CONNECT ON DATABASE portfolio TO portfolio_app;
GRANT USAGE ON SCHEMA public TO portfolio_app;
GRANT SELECT, INSERT ON TABLE public.portfolio_reports TO portfolio_app;
COMMIT;
