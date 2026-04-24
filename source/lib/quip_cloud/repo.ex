defmodule QuipCloud.Repo do
  use Ecto.Repo,
    otp_app: :quip_cloud,
    adapter: Ecto.Adapters.Postgres
end
