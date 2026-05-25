defmodule Whiteboard.Boards.Drawing do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "drawings" do
    field :board_id, :binary_id
    field :user_id, :string
    field :type, :string
    field :data, :map
    field :timestamp, :utc_datetime_usec

    timestamps(type: :utc_datetime)
  end

  def changeset(drawing, attrs) do
    drawing
    |> cast(attrs, [:board_id, :user_id, :type, :data, :timestamp])
    |> validate_required([:board_id, :user_id, :type, :data, :timestamp])
  end
end
