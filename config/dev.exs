import Config

config :whiteboard, Whiteboard.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "whiteboard_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 20,
  queue_target: 5000,
  queue_interval: 1000

config :whiteboard, WhiteboardWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "J4pK3lR9cN7qX2wM5vB8sT0yU6iO3aD1gF4hE7jK9lM0nP2qR5tV8wX0zA3cB6d",
  watchers: []

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :cors_plug,
  origin: ["*"],
  methods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
  headers: ["Authorization", "Content-Type", "Accept", "Origin", "User-Agent"]
