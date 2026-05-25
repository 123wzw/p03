defmodule WhiteboardWeb.HistoryJSON do
  alias Whiteboard.Boards.Drawing
  alias Whiteboard.Boards.Snapshot

  def index(%{history: history}) do
    %{
      data: %{
        entries: for(drawing <- history.entries, do: drawing_data(drawing)),
        total_count: history.total_count,
        limit: history.limit,
        offset: history.offset
      }
    }
  end

  def show(%{state: %Snapshot{} = snapshot}) do
    %{
      data: %{
        type: "snapshot",
        id: snapshot.id,
        name: snapshot.name,
        description: snapshot.description,
        created_by: snapshot.created_by,
        created_at: snapshot.inserted_at,
        state: snapshot.state
      }
    }
  end

  def show(%{state: state}) do
    %{
      data: %{
        type: "timestamp",
        timestamp: state.timestamp,
        drawings: for(drawing <- state.drawings, do: drawing_data(drawing))
      }
    }
  end

  defp drawing_data(%Drawing{} = drawing) do
    %{
      id: drawing.id,
      type: drawing.type,
      data: drawing.data,
      userId: drawing.user_id,
      timestamp: drawing.timestamp,
      created_at: drawing.inserted_at
    }
  end
end
