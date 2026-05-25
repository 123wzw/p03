defmodule WhiteboardWeb.BoardJSON do
  alias Whiteboard.Boards.Board
  alias Whiteboard.Boards.Drawing

  def index(%{boards: boards}) do
    %{data: for(board <- boards, do: data(board))}
  end

  def show(%{board: board}) do
    %{data: data(board)}
  end

  defp data(%Board{} = board) do
    %{
      id: board.id,
      name: board.name,
      description: board.description,
      createdBy: board.created_by,
      createdAt: board.inserted_at,
      updatedAt: board.updated_at,
      drawings: for(drawing <- board.drawings, do: drawing_data(drawing))
    }
  end

  defp drawing_data(%Drawing{} = drawing) do
    %{
      id: drawing.id,
      type: drawing.type,
      data: drawing.data,
      userId: drawing.user_id,
      timestamp: drawing.timestamp
    }
  end
end
