defmodule WhiteboardWeb.SnapshotJSON do
  alias Whiteboard.Boards.Snapshot

  def index(%{snapshots: snapshots}) do
    %{data: for(snapshot <- snapshots, do: data(snapshot))}
  end

  def show(%{snapshot: snapshot}) do
    %{data: data(snapshot)}
  end

  defp data(%Snapshot{} = snapshot) do
    %{
      id: snapshot.id,
      board_id: snapshot.board_id,
      name: snapshot.name,
      description: snapshot.description,
      created_by: snapshot.created_by,
      created_at: snapshot.inserted_at,
      state: snapshot.state
    }
  end
end
