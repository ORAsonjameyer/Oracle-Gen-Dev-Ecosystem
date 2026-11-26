"""Restore the previous business examples without updating existing rows."""
from pathlib import Path
import re
import sys

SKILL_DIR = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SKILL_DIR / 'env'))
from env_runtime import Runtime

TABLES = ('GD_DEPARTMENTS', 'GD_CUSTOMERS', 'GD_PRODUCTS', 'GD_ORDERS', 'GD_ORDER_ITEMS')


def business_sql():
    ddl = (SKILL_DIR / 'db/reference/010_db_schema.sql').read_text()
    seed = (SKILL_DIR / 'db/reference/030_db_sample_data.sql').read_text()
    definitions = re.findall(r'CREATE TABLE IF NOT EXISTS (GD_\w+)\s*(\(.*?\));', ddl, re.S)
    definitions = [(name, body) for name, body in definitions if name in TABLES]
    if [name for name, _ in definitions] != list(TABLES):
        raise ValueError('Unexpected reference business schema')
    statements = re.findall(r'MERGE INTO (GD_\w+) target\n(.*?);', seed, re.S)
    statements = [(name, body) for name, body in statements if name in TABLES]
    if [name for name, _ in statements] != list(TABLES):
        raise ValueError('Unexpected reference business samples')
    sql = """
DECLARE
  existing_rows NUMBER;
  sample_rows NUMBER;
BEGIN
  SELECT (SELECT COUNT(*) FROM gd_departments) + (SELECT COUNT(*) FROM gd_customers) +
         (SELECT COUNT(*) FROM gd_products) + (SELECT COUNT(*) FROM gd_orders) +
         (SELECT COUNT(*) FROM gd_order_items) INTO existing_rows FROM dual;
  IF existing_rows = 0 THEN
"""
    # Source MERGEs are intentionally converted to insert-only operations.
    # Never use the reference script's matched UPDATE or its broad totals UPDATE.
    for name, body in statements:
        body, count = re.subn(r'WHEN MATCHED THEN UPDATE SET.*?(?=WHEN NOT MATCHED THEN INSERT)', '', body, flags=re.S)
        if count != 1:
            raise ValueError(f'Unexpected reference merge for {name}')
        # SQLcl otherwise treats a line beginning WHEN as its WHENEVER command.
        body = body.replace('\nWHEN NOT MATCHED', ' WHEN NOT MATCHED')
        if name == 'GD_ORDERS':
            body = body.replace("'DELIVERED' status, 0 total_amount", "'DELIVERED' status, 149 total_amount")
            body = body.replace("'CONFIRMED', 0", "'CONFIRMED', 249")
            body = body.replace("'NEW', 0", "'NEW', 99")
        sql += f'MERGE INTO {name} target\n{body};\n'
    sql += """
  ELSE
    SELECT (SELECT COUNT(*) FROM gd_departments WHERE department_code IN ('DATA_AI','APEX_DEV','GOVERNANCE')) +
           (SELECT COUNT(*) FROM gd_customers WHERE customer_code IN ('CUST-1001','CUST-1002','CUST-1003')) +
           (SELECT COUNT(*) FROM gd_products WHERE product_code IN ('GENDEV-APEX','GENDEV-RAG','GENDEV-ORDS')) +
           (SELECT COUNT(*) FROM gd_orders WHERE order_number IN ('ORD-10001','ORD-10002','ORD-10003'))
      INTO sample_rows FROM dual;
    IF sample_rows != 12 THEN
      raise_application_error(-20141,'Existing business data detected; samples not changed');
    END IF;
    SELECT COUNT(*) INTO sample_rows FROM gd_order_items i
      JOIN gd_orders o ON o.order_id=i.order_id JOIN gd_products p ON p.product_id=i.product_id
      WHERE (o.order_number='ORD-10001' AND p.product_code='GENDEV-APEX')
         OR (o.order_number='ORD-10002' AND p.product_code='GENDEV-RAG')
         OR (o.order_number='ORD-10003' AND p.product_code='GENDEV-ORDS');
    IF sample_rows != 3 THEN
      raise_application_error(-20142,'Existing business items differ; preserving data');
    END IF;
  END IF;
  COMMIT;
  dbms_output.put_line('BUSINESS_SAMPLES_READY');
END;
/
"""
    return '\n'.join(line for line in sql.splitlines() if line.strip()) + '\n'


if __name__ == '__main__':
    runtime = Runtime()
    state = runtime.sql("""SELECT 'BUSINESS_TABLES=' || COUNT(*) FROM user_objects
      WHERE object_name IN ('GD_DEPARTMENTS','GD_CUSTOMERS','GD_PRODUCTS','GD_ORDERS','GD_ORDER_ITEMS')
        AND object_type IN ('TABLE','VIEW','SYNONYM');""")
    if 'BUSINESS_TABLES=0' in state:
        ddl = (SKILL_DIR / 'db/reference/010_db_schema.sql').read_text()
        definitions = re.findall(r'CREATE TABLE IF NOT EXISTS (GD_\w+)\s*(\(.*?\));', ddl, re.S)
        definitions = [(name, body) for name, body in definitions if name in TABLES]
        if [name for name, _ in definitions] != list(TABLES):
            raise ValueError('Unexpected reference business schema')
        runtime.sql('\n'.join(f'CREATE TABLE {name} {body};' for name, body in definitions))
    elif 'BUSINESS_TABLES=5' not in state:
        raise RuntimeError('Partial business schema exists; preserving existing objects')
    print(runtime.sql(business_sql(), 'BUSINESS_SAMPLES_READY').strip())
