defmodule QuipCloud.Phrases.PhraseIncrement do
  use Ecto.Schema
  import Ecto.Changeset

  schema "phrase_increments" do
    belongs_to :phrase, QuipCloud.Phrases.Phrase
    belongs_to :user, QuipCloud.Accounts.User
    field :inserted_at, :utc_datetime
  end

  def changeset(increment, attrs) do
    increment
    |> cast(attrs, [:phrase_id, :user_id])
    |> validate_required([:phrase_id, :user_id])
  end
end
