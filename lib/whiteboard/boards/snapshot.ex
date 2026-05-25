defmodule Whiteboard.Boards.Snapshot do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "snapshots" do
    field :board_id, :binary_id
    field :name, :string
    field :description, :string
    field :state, :map
    field :created_by, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(snapshot, attrs) do
    snapshot
    |> cast(attrs, [:board_id, :name, :description, :state, :created_by])
    |> validate_required([:board_id, :state])
  end
end
