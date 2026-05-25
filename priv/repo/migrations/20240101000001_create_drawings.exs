defmodule Whiteboard.Repo.Migrations.CreateDrawings do
  use Ecto.Migration

  def change do
    create table(:drawings, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :board_id, references(:boards, type: :binary_id, on_delete: :delete_all), null: false
      add :user_id, :string, null: false
      add :type, :string, null: false
      add :data, :map, null: false
      add :timestamp, :utc_datetime_usec, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:drawings, [:board_id])
    create index(:drawings, [:board_id, :inserted_at])
  end
end
