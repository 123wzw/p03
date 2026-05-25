defmodule WhiteboardWeb.SnapshotController do
  use WhiteboardWeb, :controller

  alias Whiteboard.Boards
  alias Whiteboard.Boards.Snapshot

  action_fallback WhiteboardWeb.FallbackController

  def index(conn, %{"board_id" => board_id}) do
    with {:ok, _board} <- Boards.get_board(board_id) do
      snapshots = Boards.list_snapshots(board_id)
      render(conn, :index, snapshots: snapshots)
    end
  end

  def create(conn, %{"board_id" => board_id} = params) do
    with {:ok, board} <- Boards.get_board(board_id) do
      current_state = %{
        drawings: Enum.map(board.drawings, fn d ->
          %{
            id: d.id,
            type: d.type,
            data: d.data,
            userId: d.user_id,
            timestamp: d.timestamp
          }
        end)
      }

      snapshot_attrs = %{
        board_id: board_id,
        name: Map.get(params, "name", "Snapshot #{DateTime.utc_now()}"),
        description: Map.get(params, "description"),
        created_by: Map.get(params, "createdBy"),
        state: current_state
      }

      with {:ok, %Snapshot{} = snapshot} <- Boards.create_snapshot(snapshot_attrs) do
        conn
        |> put_status(:created)
        |> render(:show, snapshot: snapshot)
      end
    end
  end

  def show(conn, %{"board_id" => board_id, "id" => id}) do
    with {:ok, _board} <- Boards.get_board(board_id),
         {:ok, snapshot} <- Boards.get_snapshot(id) do
      render(conn, :show, snapshot: snapshot)
    end
  end

  def delete(conn, %{"board_id" => board_id, "id" => id}) do
    with {:ok, _board} <- Boards.get_board(board_id),
         {:ok, snapshot} <- Boards.get_snapshot(id),
         {:ok, %Snapshot{}} <- Boards.delete_snapshot(snapshot) do
      send_resp(conn, :no_content, "")
    end
  end
end
