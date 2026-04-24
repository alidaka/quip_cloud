defmodule QuipCloud.Clouds.Cloud do
  use Ecto.Schema
  import Ecto.Changeset

  @reserved_slugs ~w(admin login register logout)

  schema "clouds" do
    field :slug, :string
    field :name, :string
    belongs_to :created_by, QuipCloud.Accounts.User, foreign_key: :created_by_id

    timestamps(type: :utc_datetime)
  end

  def changeset(cloud, attrs) do
    cloud
    |> cast(attrs, [:slug, :name, :created_by_id])
    |> validate_required([:slug, :name, :created_by_id])
    |> validate_length(:slug, min: 2, max: 50)
    |> validate_format(:slug, ~r/^[a-z0-9-]+$/,
      message: "can only contain lowercase letters, numbers, and hyphens"
    )
    |> validate_exclusion(:slug, @reserved_slugs, message: "is reserved")
    |> validate_length(:name, min: 1, max: 100)
    |> unique_constraint(:slug)
  end
end
