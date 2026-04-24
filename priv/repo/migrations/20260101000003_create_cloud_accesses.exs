defmodule QuipCloud.Repo.Migrations.CreateCloudAccesses do
  use Ecto.Migration

  def change do
    create table(:cloud_accesses, primary_key: false) do
      add :user_id, references(:users, on_delete: :delete_all), null: false, primary_key: true
      add :cloud_id, references(:clouds, on_delete: :delete_all), null: false, primary_key: true
      add :granted_by_id, references(:users, on_delete: :nilify_all)
      add :inserted_at, :utc_datetime, null: false
    end

    create index(:cloud_accesses, [:cloud_id])
  end
end
