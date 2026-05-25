defmodule WhiteboardWeb.Router do
  use WhiteboardWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api", WhiteboardWeb do
    pipe_through :api

    resources "/boards", BoardController, except: [:new, :edit] do
      resources "/history", HistoryController, only: [:index, :show]
      resources "/snapshots", SnapshotController, only: [:index, :create, :show, :delete]
    end

    get "/boards/:board_id/history/timestamp/:timestamp", HistoryController, :show_by_timestamp
  end
end
