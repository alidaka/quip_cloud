defmodule QuipCloudWeb.HomeLive do
  use QuipCloudWeb, :live_view

  alias QuipCloud.Clouds

  on_mount {QuipCloudWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    clouds = Clouds.list_clouds_for_user(socket.assigns.current_user)
    {:ok, assign(socket, clouds: clouds, page_title: "My Clouds")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-base-200">
      <.nav current_user={@current_user} />

      <main class="max-w-2xl mx-auto px-4 py-12">
        <h1 class="text-3xl font-bold mb-8">Your Clouds</h1>

        <%= if @clouds == [] do %>
          <div class="card bg-base-100 shadow">
            <div class="card-body text-center text-base-content/60">
              <p>You don't have access to any clouds yet.</p>
              <%= if @current_user.role == "admin" do %>
                <p class="mt-2">
                  <a href={~p"/admin"} class="link link-primary">Create one in the admin panel →</a>
                </p>
              <% else %>
                <p class="mt-2">Ask an admin to grant you access to a cloud.</p>
              <% end %>
            </div>
          </div>
        <% else %>
          <ul class="space-y-3">
            <%= for cloud <- @clouds do %>
              <li>
                <a
                  href={~p"/#{cloud.slug}"}
                  class="card bg-base-100 shadow hover:shadow-md transition-shadow block"
                >
                  <div class="card-body py-4 flex-row items-center justify-between">
                    <div>
                      <h2 class="font-semibold text-lg">{cloud.name}</h2>
                      <p class="text-sm text-base-content/60">/{cloud.slug}</p>
                    </div>
                    <.icon name="hero-arrow-right" class="size-5 text-base-content/40" />
                  </div>
                </a>
              </li>
            <% end %>
          </ul>
        <% end %>

        <%= if @current_user.role == "admin" do %>
          <div class="mt-8">
            <a href={~p"/admin"} class="btn btn-outline btn-sm">Admin panel</a>
          </div>
        <% end %>
      </main>
    </div>
    """
  end

  defp nav(assigns) do
    ~H"""
    <header class="navbar bg-base-100 shadow px-4 sm:px-8">
      <div class="flex-1">
        <a href={~p"/"} class="text-xl font-bold tracking-tight">QuipCloud</a>
      </div>
      <div class="flex-none gap-3 items-center">
        <span class="text-sm text-base-content/60">{@current_user.username}</span>
        <form method="delete" action={~p"/logout"}>
          <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
          <button type="submit" class="btn btn-ghost btn-sm">Log out</button>
        </form>
      </div>
    </header>
    """
  end
end
