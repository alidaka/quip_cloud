defmodule QuipCloudWeb.AdminCloudLive do
  use QuipCloudWeb, :live_view

  alias QuipCloud.{Clouds, Phrases}

  on_mount {QuipCloudWeb.UserAuth, :ensure_admin}

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    case Clouds.get_cloud_by_slug(slug) do
      nil ->
        {:ok, push_navigate(socket, to: ~p"/admin")}

      cloud ->
        phrases = Phrases.list_phrases_with_counts(cloud)
        users_with_access = Clouds.list_users_with_access(cloud.id)
        users_without_access = Clouds.list_users_without_access(cloud.id)

        {:ok,
         assign(socket,
           cloud: cloud,
           phrases: phrases,
           users_with_access: users_with_access,
           users_without_access: users_without_access,
           page_title: "Manage #{cloud.name}",
           editing_phrase_id: nil,
           edit_text: "",
           edit_error: nil
         )}
    end
  end

  @impl true
  def handle_event("start_edit", %{"id" => id, "text" => text}, socket) do
    {:noreply, assign(socket, editing_phrase_id: String.to_integer(id), edit_text: text, edit_error: nil)}
  end

  @impl true
  def handle_event("cancel_edit", _params, socket) do
    {:noreply, assign(socket, editing_phrase_id: nil, edit_text: "", edit_error: nil)}
  end

  @impl true
  def handle_event("save_edit", %{"text" => text}, socket) do
    phrase = Phrases.get_phrase!(socket.assigns.editing_phrase_id)

    case Phrases.update_phrase(phrase, String.trim(text)) do
      {:ok, _} ->
        phrases = Phrases.list_phrases_with_counts(socket.assigns.cloud)
        {:noreply, assign(socket, phrases: phrases, editing_phrase_id: nil, edit_text: "", edit_error: nil)}

      {:error, changeset} ->
        msg = changeset.errors |> Enum.map_join(", ", fn {f, {m, _}} -> "#{f}: #{m}" end)
        {:noreply, assign(socket, edit_error: msg)}
    end
  end

  @impl true
  def handle_event("delete_phrase", %{"id" => id}, socket) do
    phrase = Phrases.get_phrase!(String.to_integer(id))
    Phrases.delete_phrase(phrase)
    phrases = Phrases.list_phrases_with_counts(socket.assigns.cloud)
    {:noreply, assign(socket, phrases: phrases)}
  end

  @impl true
  def handle_event("grant_access", %{"user_id" => user_id}, socket) do
    Clouds.grant_access(
      socket.assigns.cloud.id,
      String.to_integer(user_id),
      socket.assigns.current_user.id
    )

    users_with_access = Clouds.list_users_with_access(socket.assigns.cloud.id)
    users_without_access = Clouds.list_users_without_access(socket.assigns.cloud.id)
    {:noreply, assign(socket, users_with_access: users_with_access, users_without_access: users_without_access)}
  end

  @impl true
  def handle_event("revoke_access", %{"user_id" => user_id}, socket) do
    Clouds.revoke_access(socket.assigns.cloud.id, String.to_integer(user_id))
    users_with_access = Clouds.list_users_with_access(socket.assigns.cloud.id)
    users_without_access = Clouds.list_users_without_access(socket.assigns.cloud.id)
    {:noreply, assign(socket, users_with_access: users_with_access, users_without_access: users_without_access)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-base-200">
      <header class="navbar bg-base-100 shadow px-4 sm:px-8">
        <div class="flex-1 gap-3">
          <a href={~p"/admin"} class="btn btn-ghost btn-sm">
            <.icon name="hero-arrow-left" class="size-4" />
          </a>
          <div>
            <span class="text-xl font-bold">{@cloud.name}</span>
            <span class="text-base-content/50 ml-2 text-sm">/{@cloud.slug}</span>
          </div>
        </div>
        <div class="flex-none">
          <a href={~p"/#{@cloud.slug}"} class="btn btn-ghost btn-sm">View cloud →</a>
        </div>
      </header>

      <main class="max-w-4xl mx-auto px-4 py-10 space-y-10">
        <%!-- Phrases --%>
        <section class="card bg-base-100 shadow">
          <div class="card-body">
            <h2 class="card-title">Phrases ({length(@phrases)})</h2>

            <%= if @phrases == [] do %>
              <p class="text-base-content/60">No phrases yet.</p>
            <% else %>
              <div class="overflow-x-auto">
                <table class="table table-zebra">
                  <thead>
                    <tr>
                      <th>Phrase</th>
                      <th class="text-right">Count</th>
                      <th></th>
                    </tr>
                  </thead>
                  <tbody>
                    <%= for phrase <- @phrases do %>
                      <tr>
                        <td class="w-full">
                          <%= if @editing_phrase_id == phrase.id do %>
                            <form phx-submit="save_edit" class="flex gap-2">
                              <input
                                type="text"
                                name="text"
                                value={@edit_text}
                                class="input input-bordered input-sm flex-1"
                                maxlength="1024"
                                autofocus
                              />
                              <button type="submit" class="btn btn-primary btn-sm">Save</button>
                              <button
                                type="button"
                                phx-click="cancel_edit"
                                class="btn btn-ghost btn-sm"
                              >
                                Cancel
                              </button>
                            </form>
                            <%= if @edit_error do %>
                              <p class="text-error text-xs mt-1">{@edit_error}</p>
                            <% end %>
                          <% else %>
                            {phrase.text}
                          <% end %>
                        </td>
                        <td class="text-right font-mono">{phrase.count}</td>
                        <td class="whitespace-nowrap">
                          <%= if @editing_phrase_id != phrase.id do %>
                            <button
                              phx-click="start_edit"
                              phx-value-id={phrase.id}
                              phx-value-text={phrase.text}
                              class="btn btn-ghost btn-xs"
                            >
                              Edit
                            </button>
                            <button
                              phx-click="delete_phrase"
                              phx-value-id={phrase.id}
                              data-confirm={"Delete \"#{phrase.text}\"? This cannot be undone."}
                              class="btn btn-ghost btn-xs text-error"
                            >
                              Delete
                            </button>
                          <% end %>
                        </td>
                      </tr>
                    <% end %>
                  </tbody>
                </table>
              </div>
            <% end %>
          </div>
        </section>

        <%!-- Access management --%>
        <section class="card bg-base-100 shadow">
          <div class="card-body">
            <h2 class="card-title">Access</h2>
            <p class="text-sm text-base-content/60">Admins always have access to all clouds.</p>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-6 mt-2">
              <div>
                <h3 class="font-semibold mb-2">Has access</h3>
                <%= if @users_with_access == [] do %>
                  <p class="text-base-content/50 text-sm">No users.</p>
                <% else %>
                  <ul class="space-y-1">
                    <%= for user <- @users_with_access do %>
                      <li class="flex items-center justify-between">
                        <span>{user.username}</span>
                        <button
                          phx-click="revoke_access"
                          phx-value-user_id={user.id}
                          class="btn btn-ghost btn-xs text-error"
                        >
                          Revoke
                        </button>
                      </li>
                    <% end %>
                  </ul>
                <% end %>
              </div>

              <div>
                <h3 class="font-semibold mb-2">Grant access</h3>
                <%= if @users_without_access == [] do %>
                  <p class="text-base-content/50 text-sm">All users have access.</p>
                <% else %>
                  <ul class="space-y-1">
                    <%= for user <- @users_without_access do %>
                      <%= if user.role != "admin" do %>
                        <li class="flex items-center justify-between">
                          <span>{user.username}</span>
                          <button
                            phx-click="grant_access"
                            phx-value-user_id={user.id}
                            class="btn btn-ghost btn-xs text-success"
                          >
                            Grant
                          </button>
                        </li>
                      <% end %>
                    <% end %>
                  </ul>
                <% end %>
              </div>
            </div>
          </div>
        </section>
      </main>
    </div>
    """
  end
end
