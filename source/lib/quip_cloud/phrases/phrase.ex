defmodule QuipCloud.Phrases.Phrase do
  use Ecto.Schema
  import Ecto.Changeset

  schema "phrases" do
    field :text, :string
    belongs_to :cloud, QuipCloud.Clouds.Cloud
    belongs_to :created_by, QuipCloud.Accounts.User, foreign_key: :created_by_id

    timestamps(type: :utc_datetime)
  end

  def changeset(phrase, attrs) do
    phrase
    |> cast(attrs, [:text, :cloud_id, :created_by_id])
    |> validate_required([:text, :cloud_id, :created_by_id])
    |> validate_length(:text, min: 1, max: 1024)
    |> unique_constraint([:cloud_id, :text],
      name: :phrases_cloud_id_text_index,
      message: "phrase already exists in this cloud"
    )
  end

  def update_changeset(phrase, attrs) do
    phrase
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> validate_length(:text, min: 1, max: 1024)
    |> unique_constraint([:cloud_id, :text],
      name: :phrases_cloud_id_text_index,
      message: "phrase already exists in this cloud"
    )
  end
end
