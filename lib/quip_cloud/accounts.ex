defmodule QuipCloud.Accounts do
  import Ecto.Query
  alias QuipCloud.Repo
  alias QuipCloud.Accounts.User

  def get_user(id), do: Repo.get(User, id)

  def get_user_by_username(username), do: Repo.get_by(User, username: username)

  def authenticate_user(username, password) do
    user = get_user_by_username(username)

    cond do
      user && Bcrypt.verify_pass(password, user.password_hash) ->
        {:ok, user}

      user ->
        {:error, :invalid_credentials}

      true ->
        Bcrypt.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> maybe_set_first_admin()
    |> Repo.insert()
  end

  # The first registered user becomes admin.
  defp maybe_set_first_admin(changeset) do
    if Repo.one(from u in User, select: count(u.id)) == 0 do
      Ecto.Changeset.put_change(changeset, :role, "admin")
    else
      changeset
    end
  end

  def list_users, do: Repo.all(from u in User, order_by: u.username)

  def set_user_role(user, role) when role in ["admin", "user"] do
    user
    |> Ecto.Changeset.change(%{role: role})
    |> Repo.update()
  end
end
