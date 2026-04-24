defmodule QuipCloudWeb.SessionController do
  use QuipCloudWeb, :controller

  alias QuipCloud.Accounts
  alias QuipCloudWeb.UserAuth

  def new(conn, _params) do
    render(conn, :new)
  end

  def create(conn, %{"username" => username, "password" => password}) do
    case Accounts.authenticate_user(username, password) do
      {:ok, user} ->
        conn
        |> UserAuth.log_in_user(user)
        |> put_flash(:info, "Welcome back, #{user.username}!")
        |> redirect(to: ~p"/")

      {:error, _} ->
        conn
        |> put_flash(:error, "Invalid username or password.")
        |> render(:new, username: username)
    end
  end

  def delete(conn, _params) do
    conn
    |> UserAuth.log_out_user()
    |> put_flash(:info, "Logged out.")
    |> redirect(to: ~p"/login")
  end
end
