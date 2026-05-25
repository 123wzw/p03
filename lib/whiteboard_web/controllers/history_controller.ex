defmodule WhiteboardWeb.HistoryController do
  use WhiteboardWeb, :controller

  alias Whiteboard.Boards

  action_fallback WhiteboardWeb.FallbackController

  def index(conn, %{"board_id" => board_id} = params) do
    with {:ok, _board} <- Boards.get_board(board_id) do
      limit =
        params
        |> Map.get("limit", "100")
        |> String.to_integer()

      offset =
        params
        |> Map.get("offset", "0")
        |> String.to_integer()

      history = Boards.get_history(board_id, limit: limit, offset: offset)
      render(conn, :index, history: history)
    end
  end

  def show(conn, %{"board_id" => board_id, "id" => version_id}) do
    with {:ok, _board} <- Boards.get_board(board_id),
         {:ok, state} <- Boards.get_board_state_at_version(board_id, version_id) do
      render(conn, :show, state: state)
    end
  end

  def show_by_timestamp(conn, %{"board_id" => board_id, "timestamp" => timestamp}) do
    with {:ok, _board} <- Boards.get_board(board_id),
         {:ok, datetime, _} <- DateTime.from_iso8601(timestamp),
         {:ok, state} <- Boards.get_board_state_at(board_id, datetime) do
      render(conn, :show, state: state)
    end
  end
end
