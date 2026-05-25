import Config

config :whiteboard, Whiteboard.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "whiteboard_test#{System.get_env("MIX_TEST_PARTITION")},
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :whiteboard, WhiteboardWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "2sP8nV5xQ1rT7wB4mK3jL9cH0dF6aG1eY5tU8oI3sD0vM7nP2qR5tV8wX0zA3cB6",
  server: false

config :logger, level: :warning
