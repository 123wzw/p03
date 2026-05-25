defmodule Whiteboard.Repo.Migrations.CreateBoards do
  use Ecto.Migration

  def change do
    create table(:boards, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :description, :text
      add :created_by, :string

      timestamps(type: :utc_datetime)
    end
  end
end
