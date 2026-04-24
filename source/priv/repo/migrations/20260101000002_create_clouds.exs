defmodule QuipCloud.Repo.Migrations.CreateClouds do
  use Ecto.Migration

  def change do
    create table(:clouds) do
      add :slug, :string, null: false
      add :name, :string, null: false
      add :created_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:clouds, [:slug])
    create index(:clouds, [:created_by_id])
  end
end
