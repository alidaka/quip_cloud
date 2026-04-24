defmodule QuipCloud.Clouds.CloudAccess do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  schema "cloud_accesses" do
    field :user_id, :integer, primary_key: true
    field :cloud_id, :integer, primary_key: true
    field :granted_by_id, :integer
    field :inserted_at, :utc_datetime
  end

  def changeset(access, attrs) do
    access
    |> cast(attrs, [:user_id, :cloud_id, :granted_by_id])
    |> validate_required([:user_id, :cloud_id, :granted_by_id])
    |> unique_constraint([:user_id, :cloud_id],
      name: :cloud_accesses_pkey,
      message: "user already has access to this cloud"
    )
  end
end
