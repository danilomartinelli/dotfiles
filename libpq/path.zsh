# Homebrew installs libpq keg-only, so psql, pg_dump and the other PostgreSQL
# client tools are not linked into its bin. Append them rather than prepend:
# a project that brings a full PostgreSQL keeps its own clients first.
if [[ -d $HOMEBREW_PREFIX/opt/libpq/bin ]]; then
  path+=("$HOMEBREW_PREFIX/opt/libpq/bin")
fi
