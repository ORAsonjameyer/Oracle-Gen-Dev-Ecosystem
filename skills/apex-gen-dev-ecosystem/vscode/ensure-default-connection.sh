#!/bin/sh
set -eu

CONNECTION_NAME=${GENDEV_CONNECTION_NAME:-GENDEV Playground}
CONNECTION_USER=${APP_USER:-GENDEV}
DB_HOST=${GENDEV_DB_HOST:-oraclefree}
DB_PORT=${GENDEV_DB_PORT:-1521}
DB_SERVICE=${GENDEV_DB_SERVICE:-FREEPDB1}
CONNECTIONS_DIR=${DBTOOLS_CONNECTIONS_DIR:-${HOME:-/home/coder}/.dbtools/connections}

umask 077
mkdir -p "$CONNECTIONS_DIR"

if [ -n "${APP_USER_PASSWORD:-}" ] && [ -x "${SQLCL_BIN:-}" ]; then
  temporary_sql=$(mktemp "${TMPDIR:-/tmp}/gendev-connection.XXXXXX.sql")
  temporary_output=$(mktemp "${TMPDIR:-/tmp}/gendev-connection.XXXXXX.out")
  trap 'rm -f "$temporary_sql" "$temporary_output"' EXIT HUP INT TERM

  # Keep the password out of process arguments and logs. SQLcl stores it in its
  # protected DBTools credential store after the connection succeeds.
  sql_password=$(printf '%s' "$APP_USER_PASSWORD" | sed "s/'/''/g")
  cat > "$temporary_sql" <<EOF
set define off
connect -save '$CONNECTION_NAME' -savepwd -replace -user '$CONNECTION_USER' -password '$sql_password' -url '//$DB_HOST:$DB_PORT/$DB_SERVICE'
exit
EOF
  chmod 600 "$temporary_sql" "$temporary_output"

  if "$SQLCL_BIN" -nolog "@$temporary_sql" > "$temporary_output" 2>&1 \
    && grep -Fq 'Connected.' "$temporary_output"; then
    echo "Saved SQL Developer connection '$CONNECTION_NAME' for $CONNECTION_USER@$DB_HOST:$DB_PORT/$DB_SERVICE with its password in the protected DBTools store."
    exit 0
  fi

  echo "Warning: SQLcl could not save the database password for '$CONNECTION_NAME'; preserving or creating a passwordless connection definition." >&2
  rm -f "$temporary_sql" "$temporary_output"
  trap - EXIT HUP INT TERM
fi

# Keep a connection the user already has under the same name. This allows the
# generated default to survive routine service restarts without overwriting edits.
for properties in "$CONNECTIONS_DIR"/*/dbtools.properties; do
  [ -f "$properties" ] || continue
  if grep -Fqx "name=$CONNECTION_NAME" "$properties"; then
    echo "SQL Developer connection '$CONNECTION_NAME' already exists; keeping it."
    exit 0
  fi
done

connection_dir="$CONNECTIONS_DIR/GENDEV_Playground"
mkdir -p "$connection_dir"
properties="$connection_dir/dbtools.properties"
temporary="$properties.tmp.$$"
trap 'rm -f "$temporary"' EXIT HUP INT TERM
cat > "$temporary" <<EOF
name=$CONNECTION_NAME
type=ORACLE_BASIC
connectionMode=REGULAR
userName=$CONNECTION_USER
host=$DB_HOST
port=$DB_PORT
serviceName=$DB_SERVICE
EOF
mv "$temporary" "$properties"

if [ ! -f "$connection_dir/ojdbc.properties" ]; then
  printf '%s\n' 'autoCommit=false' > "$connection_dir/ojdbc.properties"
fi

echo "Created SQL Developer connection '$CONNECTION_NAME' for $CONNECTION_USER@$DB_HOST:$DB_PORT/$DB_SERVICE."
echo "No database password was stored; SQL Developer will request it on first connect."
