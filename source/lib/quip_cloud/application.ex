defmodule QuipCloud.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    OpentelemetryBandit.setup()
    OpentelemetryPhoenix.setup(adapter: :bandit)
    OpentelemetryEcto.setup([:quip_cloud, :repo])

    children = [
      QuipCloudWeb.Telemetry,
      QuipCloud.Repo,
      {DNSCluster, query: Application.get_env(:quip_cloud, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: QuipCloud.PubSub},
      # Start a worker by calling: QuipCloud.Worker.start_link(arg)
      # {QuipCloud.Worker, arg},
      # Start to serve requests, typically the last entry
      QuipCloudWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: QuipCloud.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    QuipCloudWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
