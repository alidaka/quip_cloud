defmodule QuipCloudWeb.CloudLive do
  use QuipCloudWeb, :live_view

  alias QuipCloud.{Clouds, Phrases}

  on_mount {QuipCloudWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    case Clouds.get_cloud_by_slug(slug) do
      nil ->
        {:ok, push_navigate(socket, to: ~p"/")}

      cloud ->
        if Clouds.has_access?(socket.assigns.current_user, cloud) do
          if connected?(socket) do
            Phoenix.PubSub.subscribe(QuipCloud.PubSub, "cloud:#{slug}")
          end

          phrases = Phrases.list_phrases(cloud)

          {:ok,
           assign(socket,
             cloud: cloud,
             phrases: phrases,
             page_title: cloud.name,
             phrase_text: "",
             phrase_error: nil
           )}
        else
          {:ok,
           socket
           |> put_flash(:error, "You don't have access to that cloud.")
           |> push_navigate(to: ~p"/")}
        end
    end
  end

  @impl true
  def handle_event("add_phrase", %{"text" => text}, socket) do
    text = String.trim(text)

    case Phrases.create_phrase(socket.assigns.cloud, socket.assigns.current_user, text) do
      {:ok, _phrase} ->
        phrases = Phrases.list_phrases(socket.assigns.cloud)

        Phoenix.PubSub.broadcast(
          QuipCloud.PubSub,
          "cloud:#{socket.assigns.cloud.slug}",
          {:phrases_updated, phrases}
        )

        {:noreply, assign(socket, phrase_text: "", phrase_error: nil)}

      {:error, changeset} ->
        msg =
          changeset.errors
          |> Keyword.get(:text, {"invalid", []})
          |> elem(0)

        {:noreply, assign(socket, phrase_error: msg)}
    end
  end

  @impl true
  def handle_event("increment", %{"id" => id}, socket) do
    id = String.to_integer(id)

    if Phrases.phrase_in_cloud?(id, socket.assigns.cloud.id) do
      phrase = Phrases.get_phrase!(id)
      Phrases.increment_phrase(phrase, socket.assigns.current_user)
      phrases = Phrases.list_phrases(socket.assigns.cloud)

      Phoenix.PubSub.broadcast(
        QuipCloud.PubSub,
        "cloud:#{socket.assigns.cloud.slug}",
        {:phrases_updated, phrases}
      )
    end

    {:noreply, socket}
  end

  @impl true
  def handle_info({:phrases_updated, phrases}, socket) do
    {:noreply, assign(socket, phrases: phrases)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="flex flex-col h-screen bg-base-100">
      <%!-- Header --%>
      <header class="navbar bg-base-100 border-b border-base-300 px-4 shrink-0">
        <div class="flex-1 gap-3">
          <a href={~p"/"} class="btn btn-ghost btn-sm">
            <.icon name="hero-arrow-left" class="size-4" />
          </a>
          <h1 class="font-bold text-lg">{@cloud.name}</h1>
          <span class="text-sm text-base-content/50">/{@cloud.slug}</span>
        </div>
        <div class="flex-none gap-3 items-center">
          <%= if @current_user.role == "admin" do %>
            <a href={~p"/admin/clouds/#{@cloud.slug}"} class="btn btn-ghost btn-sm">Manage</a>
          <% end %>
          <span class="text-sm text-base-content/60 hidden sm:block">
            {@current_user.username}
          </span>
          <form method="delete" action={~p"/logout"}>
            <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
            <button type="submit" class="btn btn-ghost btn-sm">Log out</button>
          </form>
        </div>
      </header>

      <%!-- Word cloud canvas --%>
      <div
        id="word-cloud"
        phx-hook="WordCloud"
        class="flex-1 overflow-hidden"
        data-phrases={Jason.encode!(@phrases)}
      >
      </div>

      <%!-- Add phrase bar --%>
      <div class="shrink-0 border-t border-base-300 bg-base-100 px-4 py-3">
        <form phx-submit="add_phrase" class="flex gap-2 max-w-2xl mx-auto">
          <input
            type="text"
            name="text"
            value={@phrase_text}
            placeholder="Type a phrase and press Enter to add…"
            class={"input input-bordered flex-1 #{if @phrase_error, do: "input-error"}"}
            maxlength="1024"
            autocomplete="off"
          />
          <button type="submit" class="btn btn-primary">Add</button>
        </form>
        <%= if @phrase_error do %>
          <p class="text-error text-sm mt-1 max-w-2xl mx-auto">{@phrase_error}</p>
        <% end %>
        <p class="text-xs text-base-content/40 mt-1 max-w-2xl mx-auto">
          Click any phrase to log an occurrence (+1).
        </p>
      </div>
    </div>
    """
  end
end
