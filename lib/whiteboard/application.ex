defmodule Whiteboard.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Whiteboard.Repo,
      {Phoenix.PubSub,
       name: Whiteboard.PubSub,
       adapter: Phoenix.PubSub.PG2,
       pool_size: System.schedulers_online()},
      Whiteboard.DrawingBuffer,
      WhiteboardWeb.CursorThrottle,
      WhiteboardWeb.BoardChannel.Monitor,
      {Telemetry.Metrics.ConsoleReporter, metrics: WhiteboardWeb.Telemetry.metrics()},
      WhiteboardWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Whiteboard.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    WhiteboardWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
