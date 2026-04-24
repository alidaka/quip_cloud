defmodule QuipCloudWeb.PageController do
  use QuipCloudWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
