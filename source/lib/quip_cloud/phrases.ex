defmodule QuipCloud.Phrases do
  import Ecto.Query
  alias QuipCloud.Repo
  alias QuipCloud.Phrases.{Phrase, PhraseCount, PhraseIncrement}

  @doc """
  Returns all phrases for a cloud with their total counts, ordered by count descending.
  Each entry is a map with :id, :text, :count.
  """
  def list_phrases(cloud) do
    from(p in Phrase,
      where: p.cloud_id == ^cloud.id,
      left_join: pc in PhraseCount,
      on: pc.phrase_id == p.id,
      select: %{id: p.id, text: p.text, count: coalesce(pc.total_count, 0)},
      order_by: [desc: coalesce(pc.total_count, 0), asc: p.text]
    )
    |> Repo.all()
  end

  @doc """
  Returns all phrases for a cloud with their total counts as Phrase structs
  (for admin listing with full metadata).
  """
  def list_phrases_with_counts(cloud) do
    from(p in Phrase,
      where: p.cloud_id == ^cloud.id,
      left_join: pc in PhraseCount,
      on: pc.phrase_id == p.id,
      select: %{
        id: p.id,
        text: p.text,
        count: coalesce(pc.total_count, 0),
        inserted_at: p.inserted_at
      },
      order_by: [desc: coalesce(pc.total_count, 0), asc: p.text]
    )
    |> Repo.all()
  end

  def get_phrase!(id), do: Repo.get!(Phrase, id)

  def create_phrase(cloud, user, text) do
    Repo.transaction(fn ->
      phrase =
        %Phrase{}
        |> Phrase.changeset(%{text: text, cloud_id: cloud.id, created_by_id: user.id})
        |> Repo.insert!()

      now = DateTime.utc_now() |> DateTime.truncate(:second)

      Repo.insert!(%PhraseCount{phrase_id: phrase.id, total_count: 0, updated_at: now})

      phrase
    end)
  end

  def increment_phrase(phrase, user) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    Repo.transaction(fn ->
      Repo.insert!(%PhraseIncrement{
        phrase_id: phrase.id,
        user_id: user.id,
        inserted_at: now
      })

      from(pc in PhraseCount, where: pc.phrase_id == ^phrase.id)
      |> Repo.update_all(inc: [total_count: 1], set: [updated_at: now])
    end)
  end

  def update_phrase(phrase, text) do
    phrase
    |> Phrase.update_changeset(%{text: text})
    |> Repo.update()
  end

  def delete_phrase(phrase) do
    Repo.delete(phrase)
  end

  @doc """
  Verify that a phrase belongs to the given cloud (for security checks).
  """
  def phrase_in_cloud?(phrase_id, cloud_id) do
    Repo.exists?(from p in Phrase, where: p.id == ^phrase_id and p.cloud_id == ^cloud_id)
  end
end
