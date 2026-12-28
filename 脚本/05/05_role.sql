BEGIN;
CREATE SCHEMA review5_57;
CREATE ROLE demo_57 LOGIN PASSWORD 'ROLE_PASSWORD';
GRANT USAGE,CREATE ON SCHEMA review5_57 TO demo_57;
SELECT has_tablespace_privilege('demo_57','lab5_data','CREATE') AS before_grant;
GRANT CREATE ON TABLESPACE lab5_data TO demo_57;
SELECT has_tablespace_privilege('demo_57','lab5_data','CREATE') AS after_grant;
SET SESSION AUTHORIZATION demo_57 PASSWORD 'ROLE_PASSWORD';
CREATE TABLE review5_57.probe (k int) TABLESPACE lab5_data;
SELECT current_user,tablename,tableowner,tablespace FROM pg_tables
 WHERE schemaname='review5_57';
RESET SESSION AUTHORIZATION;
REVOKE CREATE ON TABLESPACE lab5_data FROM demo_57;
SELECT has_tablespace_privilege('demo_57','lab5_data','CREATE') AS after_revoke;
ROLLBACK;
