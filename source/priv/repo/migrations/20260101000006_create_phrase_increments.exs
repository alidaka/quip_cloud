defmodule QuipCloud.Repo.Migrations.CreatePhraseIncrements do
  use Ecto.Migration

  def change do
    create table(:phrase_increments) do
      add :phrase_id, references(:phrases, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :nilify_all)
      add :inserted_at, :utc_datetime, null: false
    end

    create index(:phrase_increments, [:phrase_id])
    create index(:phrase_increments, [:user_id])
  end
end
