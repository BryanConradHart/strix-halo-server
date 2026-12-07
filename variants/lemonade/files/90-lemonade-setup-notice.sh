# Lemonade starts without a key (the API is then unauthenticated), so there is
# nothing to complete for the service to run. This notice only reminds an
# interactive login to set an API key when none is configured yet, because an
# unauthenticated API must not be reachable beyond loopback. It runs nothing.
if [ -t 0 ] && [ -t 1 ] && ! grep -qs '^LEMONADE_API_KEY=' /etc/lemonade/server-user.env; then
  printf '\nLemonade Server is running without an API key: the API is unauthenticated.\n'
  printf 'Keep it on loopback, or add a key via the customizer:\n'
  printf 'https://bryanconradhart.github.io/strix-halo-server/install/lemonade.html\n'
  printf 'The generated files can be applied during install or on this running machine.\n'
fi
