defmodule WhiteboardWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :whiteboard

  @session_options [
    store: :cookie,
    key: "_whiteboard_key",
    signing_salt: "HfS9T8xK",
    same_site: "Lax"
  ]

  socket "/socket", WhiteboardWeb.UserSocket,
    websocket: [timeout: 45_000],
    longpoll: false

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug CORSPlug
  plug WhiteboardWeb.Router
end
