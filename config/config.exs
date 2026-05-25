import Config

config :whiteboard,
  ecto_repos: [Whiteboard.Repo]

config :whiteboard, WhiteboardWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Phoenix.Endpoint.Cowboy2Adapter,
  render_errors: [
    formats: [json: WhiteboardWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Whiteboard.PubSub,
  live_view: [signing_salt: "8dR3hNpQ"]

config :whiteboard, Whiteboard.PubSub,
  adapter: Phoenix.PubSub.PG2,
  pool_size: System.schedulers_online()

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id],
  level: :info

config :phoenix, :json_library, Jason

config :phoenix, :logger, false

import_config "#{config_env()}.exs"
