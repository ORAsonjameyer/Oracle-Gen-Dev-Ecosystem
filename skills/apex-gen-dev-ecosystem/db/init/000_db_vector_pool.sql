-- Persist the CDB vector-pool size before the HNSW index is attempted.
-- The setting takes effect after the next database restart.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

ALTER SYSTEM SET vector_memory_size = 128M SCOPE = SPFILE;

PROMPT VECTOR_MEMORY_SIZE=128M persisted in the CDB SPFILE.
PROMPT Restart oraclefree before the startup script creates the HNSW index.
