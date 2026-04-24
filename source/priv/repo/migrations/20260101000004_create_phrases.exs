defmodule QuipCloud.Repo.Migrations.CreatePhrases do
  use Ecto.Migration

  def change do
    create table(:phrases) do
      add :text, :string, size: 1024, null: false
      add :cloud_id, references(:clouds, on_delete: :delete_all), null: false
      add :created_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create index(:phrases, [:cloud_id])
    create unique_index(:phrases, [:cloud_id, :text])
  end
end
