defmodule QuipCloud.Repo.Migrations.CreatePhraseCounts do
  use Ecto.Migration

  def change do
    create table(:phrase_counts, primary_key: false) do
      add :phrase_id, references(:phrases, on_delete: :delete_all), null: false, primary_key: true
      add :total_count, :integer, null: false, default: 0
      add :updated_at, :utc_datetime, null: false
    end
  end
end
