defmodule QuipCloudWeb.RegistrationController do
  use QuipCloudWeb, :controller

  alias QuipCloud.Accounts
  alias QuipCloudWeb.UserAuth

  def new(conn, _params) do
    render(conn, :new)
  end

  def create(conn, %{"username" => username, "password" => password}) do
    case Accounts.register_user(%{username: username, password: password}) do
      {:ok, user} ->
        conn
        |> UserAuth.log_in_user(user)
        |> put_flash(:info, "Welcome, #{user.username}!")
        |> redirect(to: ~p"/")

      {:error, changeset} ->
        errors = format_errors(changeset)

        conn
        |> put_flash(:error, errors)
        |> render(:new, username: username)
    end
  end

  defp format_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
    |> Enum.map_join(", ", fn {field, msgs} -> "#{field} #{Enum.join(msgs, ", ")}" end)
  end
end
