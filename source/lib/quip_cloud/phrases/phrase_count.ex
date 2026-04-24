defmodule QuipCloud.Phrases.PhraseCount do
  use Ecto.Schema

  @primary_key false
  schema "phrase_counts" do
    field :phrase_id, :integer, primary_key: true
    field :total_count, :integer, default: 0
    field :updated_at, :utc_datetime
  end
end
