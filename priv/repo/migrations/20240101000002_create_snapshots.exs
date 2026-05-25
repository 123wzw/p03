defmodule Whiteboard.Repo.Migrations.CreateSnapshots do
  use Ecto.Migration

  def change do
    create table(:snapshots, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :board_id, references(:boards, type: :binary_id, on_delete: :delete_all), null: false
      add :name, :string
      add :description, :text
      add :state, :map, null: false
      add :created_by, :string

      timestamps(type: :utc_datetime)
    end

    create index(:snapshots, [:board_id])
    create index(:snapshots, [:board_id, :inserted_at])
  end
end
