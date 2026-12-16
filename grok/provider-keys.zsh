# Grok's GitHub MCP server, from its installed plugins, authenticates with
# GITHUB_PERSONAL_ACCESS_TOKEN from Grok's environment. No shell exports it:
# this starts Grok with the keys of its own store, so nothing else started from
# the shell inherits the token.
grok() {
  with-provider-keys grok -- grok "$@"
}
