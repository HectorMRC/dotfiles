{
  config,
  pkgs,
  root,
  ...
}:
let
  credentialsDirectory = "/run/credentials/opentelemetry-collector.service";
in
{
  age.secrets = {
    grafana-cloud-instance-id.file =
      root + "/secrets/${config.networking.hostName}-grafana-cloud-instance-id.age";

    grafana-cloud-api-token.file =
      root + "/secrets/${config.networking.hostName}-grafana-cloud-api-token.age";
  };

  services.opentelemetry-collector = {
    enable = true;
    package = pkgs.opentelemetry-collector-contrib;

    settings = {
      receivers.host_metrics = {
        collection_interval = "30s";
        scrapers = {
          cpu = { };
          memory = { };
          network = { };
        };
      };

      processors = {
        resourcedetection = {
          detectors = [ "system" ];
          system.hostname_sources = [ "os" ];
        };

        batch = {
          send_batch_size = 1024;
          timeout = "30s";
        };
      };

      exporters.otlp_http = {
        endpoint = "https://otlp-gateway-prod-eu-west-8.aws-eu-west-3-0.grafana.net/otlp";
        auth.authenticator = "basic_auth/grafana_cloud";

      };

      service.pipelines.metrics = {
        receivers = [
          "host_metrics"
        ];
        processors = [
          "batch"
          "resourcedetection"
        ];
        exporters = [
          "otlp_http"
        ];
      };

      service.extensions = [
        "basic_auth/grafana_cloud"
      ];

      extensions."basic_auth/grafana_cloud".client_auth = {
        username_file = "${credentialsDirectory}/grafana-cloud-instance-id";
        password_file = "${credentialsDirectory}/grafana-cloud-api-token";
      };
    };
  };

  systemd.services.opentelemetry-collector.serviceConfig.LoadCredential = [
    "grafana-cloud-instance-id:${config.age.secrets.grafana-cloud-instance-id.path}"
    "grafana-cloud-api-token:${config.age.secrets.grafana-cloud-api-token.path}"
  ];
}
