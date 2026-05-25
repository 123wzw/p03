defmodule Whiteboard.Boards.Board do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "boards" do
    field :name, :string
    field :description, :string
    field :created_by, :string

    has_many :drawings, Whiteboard.Boards.Drawing

    timestamps(type: :utc_datetime)
  end

  def changeset(board, attrs) do
    board
    |> cast(attrs, [:name, :description, :created_by])
    |> validate_required([:name])
  end
end
