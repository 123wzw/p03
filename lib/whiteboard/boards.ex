defmodule Whiteboard.Boards do
  import Ecto.Query
  alias Whiteboard.Repo
  alias Whiteboard.Boards.Board
  alias Whiteboard.Boards.Drawing
  alias Whiteboard.Boards.Snapshot

  def list_boards do
    Repo.all(Board)
  end

  def get_board!(id) do
    Board
    |> Repo.get!(id)
    |> Repo.preload(:drawings)
  end

  def get_board(id) do
    case Repo.get(Board, id) do
      nil -> {:error, :not_found}
      board -> {:ok, Repo.preload(board, :drawings)}
    end
  end

  def create_board(attrs \\ %{}) do
    %Board{}
    |> Board.changeset(attrs)
    |> Repo.insert()
  end

  def update_board(%Board{} = board, attrs) do
    board
    |> Board.changeset(attrs)
    |> Repo.update()
  end

  def delete_board(%Board{} = board) do
    Repo.delete(board)
  end

  def change_board(%Board{} = board, attrs \\ %{}) do
    Board.changeset(board, attrs)
  end

  def create_drawing(attrs \\ %{}) do
    %Drawing{}
    |> Drawing.changeset(attrs)
    |> Repo.insert()
  end

  def list_drawings(board_id) do
    Drawing
    |> where([d], d.board_id == ^board_id)
    |> order_by([d], asc: d.inserted_at)
    |> Repo.all()
  end

  def list_drawings(board_id, opts) do
    base_query =
      Drawing
      |> where([d], d.board_id == ^board_id)

    base_query =
      case Keyword.get(opts, :before) do
        nil -> base_query
        before -> where(base_query, [d], d.inserted_at < ^before)
      end

    base_query =
      case Keyword.get(opts, :after) do
        nil -> base_query
        after_dt -> where(base_query, [d], d.inserted_at > ^after_dt)
      end

    base_query =
      case Keyword.get(opts, :limit) do
        nil -> base_query
        limit -> limit(base_query, ^limit)
      end

    base_query
    |> order_by([d], asc: d.inserted_at)
    |> Repo.all()
  end

  def delete_drawings(board_id) do
    Drawing
    |> where([d], d.board_id == ^board_id)
    |> Repo.delete_all()
  end

  def delete_drawings_after(board_id, timestamp) do
    Drawing
    |> where([d], d.board_id == ^board_id)
    |> where([d], d.inserted_at > ^timestamp)
    |> Repo.delete_all()
  end

  def create_snapshot(attrs \\ %{}) do
    %Snapshot{}
    |> Snapshot.changeset(attrs)
    |> Repo.insert()
  end

  def list_snapshots(board_id) do
    Snapshot
    |> where([s], s.board_id == ^board_id)
    |> order_by([s], desc: s.inserted_at)
    |> Repo.all()
  end

  def get_snapshot!(id) do
    Repo.get!(Snapshot, id)
  end

  def get_snapshot(id) do
    case Repo.get(Snapshot, id) do
      nil -> {:error, :not_found}
      snapshot -> {:ok, snapshot}
    end
  end

  def delete_snapshot(%Snapshot{} = snapshot) do
    Repo.delete(snapshot)
  end

  def get_board_state_at(board_id, timestamp) do
    drawings =
      Drawing
      |> where([d], d.board_id == ^board_id)
      |> where([d], d.inserted_at <= ^timestamp)
      |> order_by([d], asc: d.inserted_at)
      |> Repo.all()

    {:ok, %{drawings: drawings, timestamp: timestamp}}
  end

  def get_board_state_at_version(board_id, version_id) when is_binary(version_id) do
    case get_snapshot(version_id) do
      {:ok, snapshot} ->
        {:ok, snapshot}

      {:error, :not_found} ->
        case get_board_state_at(board_id, parse_version_id(version_id)) do
          {:ok, state} -> {:ok, state}
          error -> error
        end
    end
  end

  def get_history(board_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, 100)
    offset = Keyword.get(opts, :offset, 0)

    drawings =
      Drawing
      |> where([d], d.board_id == ^board_id)
      |> order_by([d], desc: d.inserted_at)
      |> limit(^limit)
      |> offset(^offset)
      |> Repo.all()

    total_count =
      Drawing
      |> where([d], d.board_id == ^board_id)
      |> Repo.aggregate(:count, :id)

    %{
      entries: drawings,
      total_count: total_count,
      limit: limit,
      offset: offset
    }
  end

  defp parse_version_id(version_id) do
    case DateTime.from_iso8601(version_id) do
      {:ok, datetime, _} -> datetime
      {:error, _} -> DateTime.utc_now()
    end
  end
end
