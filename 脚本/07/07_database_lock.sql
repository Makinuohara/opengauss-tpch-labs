CREATE DATABASE review57_object DBCOMPATIBILITY 'PG';
SELECT oid FROM pg_database WHERE datname='review57_object';
BEGIN;
ALTER DATABASE review57_object RENAME TO review57_renamed;
SELECT locktype,mode,database,relation,classid,objid,granted
FROM pg_locks WHERE pid=pg_backend_pid();
ROLLBACK;
DROP DATABASE review57_object;
