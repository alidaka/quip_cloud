defmodule QuipCloud.Clouds do
  import Ecto.Query
  alias QuipCloud.Repo
  alias QuipCloud.Accounts.User
  alias QuipCloud.Clouds.{Cloud, CloudAccess}

  def get_cloud_by_slug(slug), do: Repo.get_by(Cloud, slug: slug)

  def get_cloud_by_slug!(slug), do: Repo.get_by!(Cloud, slug: slug)

  def list_clouds_for_user(%User{role: "admin"}) do
    Repo.all(from c in Cloud, order_by: c.name)
  end

  def list_clouds_for_user(%User{id: user_id}) do
    from(c in Cloud,
      join: a in CloudAccess,
      on: a.cloud_id == c.id and a.user_id == ^user_id,
      order_by: c.name
    )
    |> Repo.all()
  end

  def has_access?(%User{role: "admin"}, _cloud), do: true

  def has_access?(%User{id: user_id}, %Cloud{id: cloud_id}) do
    Repo.exists?(
      from a in CloudAccess,
        where: a.user_id == ^user_id and a.cloud_id == ^cloud_id
    )
  end

  def create_cloud(attrs) do
    %Cloud{}
    |> Cloud.changeset(attrs)
    |> Repo.insert()
  end

  def grant_access(cloud_id, user_id, granted_by_id) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    %CloudAccess{
      user_id: user_id,
      cloud_id: cloud_id,
      granted_by_id: granted_by_id,
      inserted_at: now
    }
    |> Repo.insert(on_conflict: :nothing, conflict_target: [:user_id, :cloud_id])
  end

  def revoke_access(cloud_id, user_id) do
    from(a in CloudAccess,
      where: a.cloud_id == ^cloud_id and a.user_id == ^user_id
    )
    |> Repo.delete_all()
  end

  def list_users_with_access(cloud_id) do
    from(u in User,
      join: a in CloudAccess,
      on: a.user_id == u.id and a.cloud_id == ^cloud_id,
      order_by: u.username
    )
    |> Repo.all()
  end

  def list_users_without_access(cloud_id) do
    from(u in User,
      where:
        u.id not in subquery(
          from a in CloudAccess,
            where: a.cloud_id == ^cloud_id,
            select: a.user_id
        ),
      order_by: u.username
    )
    |> Repo.all()
  end
end
