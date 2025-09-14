-- Create application user with limited privileges
-- This script runs automatically when the PostgreSQL container starts

-- Create the application user
CREATE USER appuser WITH PASSWORD 'apppassword';

-- Grant necessary privileges to the application user
GRANT CONNECT ON DATABASE taskdb TO appuser;
GRANT USAGE ON SCHEMA public TO appuser;
GRANT CREATE ON SCHEMA public TO appuser;

-- Grant table privileges (for existing and future tables)
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO appuser;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO appuser;

-- Grant privileges for future tables and sequences
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO appuser;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO appuser;

-- Log the user creation
\echo 'Application user "appuser" created successfully with limited privileges'
