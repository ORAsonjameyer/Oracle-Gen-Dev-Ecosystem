-- Persist the CDB vector-pool size for database vector workloads.
-- The setting takes effect after the next database restart.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

ALTER SYSTEM SET vector_memory_size = 128M SCOPE = SPFILE;

PROMPT VECTOR_MEMORY_SIZE=128M persisted in the CDB SPFILE.
PROMPT Restart oraclefree to activate this setting.
