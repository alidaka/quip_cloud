defmodule QuipCloudWeb.AdminLive do
  use QuipCloudWeb, :live_view

  alias QuipCloud.{Accounts, Clouds}

  on_mount {QuipCloudWeb.UserAuth, :ensure_admin}

  @impl true
  def mount(_params, _session, socket) do
    clouds = Clouds.list_clouds_for_user(socket.assigns.current_user)
    users = Accounts.list_users()

    {:ok,
     assign(socket,
       clouds: clouds,
       users: users,
       page_title: "Admin",
       cloud_form: %{"slug" => "", "name" => ""},
       cloud_error: nil,
       # For managing access: selected cloud id
       access_cloud_id: nil,
       access_user_id: nil
     )}
  end

  @impl true
  def handle_event("create_cloud", %{"slug" => slug, "name" => name}, socket) do
    case Clouds.create_cloud(%{
           slug: slug,
           name: name,
           created_by_id: socket.assigns.current_user.id
         }) do
      {:ok, _cloud} ->
        clouds = Clouds.list_clouds_for_user(socket.assigns.current_user)

        {:noreply,
         assign(socket,
           clouds: clouds,
           cloud_form: %{"slug" => "", "name" => ""},
           cloud_error: nil
         )}

      {:error, changeset} ->
        msg =
          changeset.errors
          |> Enum.map_join(", ", fn {field, {msg, _}} -> "#{field}: #{msg}" end)

        {:noreply, assign(socket, cloud_error: msg, cloud_form: %{"slug" => slug, "name" => name})}
    end
  end

  @impl true
  def handle_event("grant_access", %{"cloud_id" => cloud_id, "user_id" => user_id}, socket) do
    Clouds.grant_access(
      String.to_integer(cloud_id),
      String.to_integer(user_id),
      socket.assigns.current_user.id
    )

    {:noreply, socket}
  end

  @impl true
  def handle_event("revoke_access", %{"cloud_id" => cloud_id, "user_id" => user_id}, socket) do
    Clouds.revoke_access(String.to_integer(cloud_id), String.to_integer(user_id))
    {:noreply, socket}
  end

  @impl true
  def handle_event("set_role", %{"user_id" => user_id, "role" => role}, socket) do
    user = Accounts.get_user(String.to_integer(user_id))

    if user && user.id != socket.assigns.current_user.id do
      Accounts.set_user_role(user, role)
      users = Accounts.list_users()
      {:noreply, assign(socket, users: users)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-base-200">
      <header class="navbar bg-base-100 shadow px-4 sm:px-8">
        <div class="flex-1 gap-3">
          <a href={~p"/"} class="btn btn-ghost btn-sm">
            <.icon name="hero-arrow-left" class="size-4" />
          </a>
          <span class="text-xl font-bold">Admin</span>
        </div>
        <div class="flex-none gap-3 items-center">
          <span class="text-sm text-base-content/60">{@current_user.username}</span>
          <form method="delete" action={~p"/logout"}>
            <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
            <button type="submit" class="btn btn-ghost btn-sm">Log out</button>
          </form>
        </div>
      </header>

      <main class="max-w-4xl mx-auto px-4 py-10 space-y-10">
        <%!-- Create cloud --%>
        <section class="card bg-base-100 shadow">
          <div class="card-body">
            <h2 class="card-title">Create Cloud</h2>

            <form phx-submit="create_cloud" class="flex gap-3 flex-wrap items-end">
              <div class="form-control">
                <label class="label"><span class="label-text">Slug</span></label>
                <input
                  type="text"
                  name="slug"
                  value={@cloud_form["slug"]}
                  placeholder="book-club"
                  class="input input-bordered"
                  pattern="[a-z0-9-]+"
                  title="Lowercase letters, numbers, and hyphens only"
                  required
                />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text">Name</span></label>
                <input
                  type="text"
                  name="name"
                  value={@cloud_form["name"]}
                  placeholder="Book Club"
                  class="input input-bordered"
                  required
                />
              </div>
              <button type="submit" class="btn btn-primary">Create</button>
            </form>

            <%= if @cloud_error do %>
              <p class="text-error text-sm mt-1">{@cloud_error}</p>
            <% end %>
          </div>
        </section>

        <%!-- Clouds list --%>
        <section class="card bg-base-100 shadow">
          <div class="card-body">
            <h2 class="card-title">Clouds</h2>

            <%= if @clouds == [] do %>
              <p class="text-base-content/60">No clouds yet.</p>
            <% else %>
              <div class="overflow-x-auto">
                <table class="table table-zebra">
                  <thead>
                    <tr>
                      <th>Name</th>
                      <th>Slug</th>
                      <th></th>
                    </tr>
                  </thead>
                  <tbody>
                    <%= for cloud <- @clouds do %>
                      <tr>
                        <td class="font-medium">{cloud.name}</td>
                        <td class="text-base-content/60">/{cloud.slug}</td>
                        <td>
                          <a href={~p"/admin/clouds/#{cloud.slug}"} class="btn btn-ghost btn-xs">
                            Manage →
                          </a>
                        </td>
                      </tr>
                    <% end %>
                  </tbody>
                </table>
              </div>
            <% end %>
          </div>
        </section>

        <%!-- Users list --%>
        <section class="card bg-base-100 shadow">
          <div class="card-body">
            <h2 class="card-title">Users</h2>

            <div class="overflow-x-auto">
              <table class="table table-zebra">
                <thead>
                  <tr>
                    <th>Username</th>
                    <th>Role</th>
                    <th>Change role</th>
                  </tr>
                </thead>
                <tbody>
                  <%= for user <- @users do %>
                    <tr>
                      <td class="font-medium">{user.username}</td>
                      <td>
                        <span class={[
                          "badge badge-sm",
                          if(user.role == "admin", do: "badge-primary", else: "badge-ghost")
                        ]}>
                          {user.role}
                        </span>
                      </td>
                      <td>
                        <%= if user.id != @current_user.id do %>
                          <%= if user.role == "admin" do %>
                            <button
                              phx-click="set_role"
                              phx-value-user_id={user.id}
                              phx-value-role="user"
                              class="btn btn-ghost btn-xs"
                            >
                              Demote
                            </button>
                          <% else %>
                            <button
                              phx-click="set_role"
                              phx-value-user_id={user.id}
                              phx-value-role="admin"
                              class="btn btn-ghost btn-xs"
                            >
                              Make admin
                            </button>
                          <% end %>
                        <% else %>
                          <span class="text-base-content/40 text-xs">(you)</span>
                        <% end %>
                      </td>
                    </tr>
                  <% end %>
                </tbody>
              </table>
            </div>
          </div>
        </section>
      </main>
    </div>
    """
  end
end
