# vultr-cli reads VULTR_API_KEY from its environment. No shell exports it: this
# starts the CLI with the keys of its own store, so nothing else started from
# the shell inherits the key.
vultr-cli() {
  with-provider-keys vultr -- vultr-cli "$@"
}
