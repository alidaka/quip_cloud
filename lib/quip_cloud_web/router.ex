defmodule QuipCloudWeb.Router do
  use QuipCloudWeb, :router

  import QuipCloudWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {QuipCloudWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  # Auth routes — no login required
  scope "/", QuipCloudWeb do
    pipe_through :browser

    get "/login", SessionController, :new
    post "/login", SessionController, :create
    delete "/logout", SessionController, :delete
    get "/register", RegistrationController, :new
    post "/register", RegistrationController, :create
  end

  # Admin routes — must be declared before /:slug to take priority
  scope "/admin", QuipCloudWeb do
    pipe_through [:browser, :require_authenticated_user, :require_admin_user]

    live "/", AdminLive
    live "/clouds/:slug", AdminCloudLive
  end

  # Authenticated app routes
  scope "/", QuipCloudWeb do
    pipe_through [:browser, :require_authenticated_user]

    live "/", HomeLive
    live "/:slug", CloudLive
  end
end
