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
      receivers = {
        host_metrics = {
          collection_interval = "30s";
          scrapers = {
            cpu = { };
            memory = { };
            network = { };
          };
        };

        systemd = {
          scope = "system";
          units = [ "*.service" ];
          metrics."systemd.service.restarts".enabled = true;
        };

        "journald/services" = {
          units = [ "*.service" ];
          priority = "info";
          start_at = "end";

          storage = "file_storage";

          convert_to_semantic_conventions = true;
        };
      };

      processors = {
        resourcedetection = {
          detectors = [ "system" ];
          system.hostname_sources = [ "os" ];
        };

        "groupbyattrs/systemd_unit_to_resource".keys = [ "journald._SYSTEMD_UNIT" ];

        "resource/service_name_from_systemd_unit".attributes = [
          {
            key = "service.name";
            from_attribute = "systemd.unit.name";
            action = "upsert";
          }
        ];

        "resource/service_name_from_journald_unit".attributes = [
          {
            key = "service.name";
            from_attribute = "journald._SYSTEMD_UNIT";
            action = "upsert";
          }
        ];

        batch = {
          send_batch_size = 1024;
          timeout = "30s";
        };
      };

      exporters.otlp_http = {
        endpoint = "https://otlp-gateway-prod-eu-west-8.aws-eu-west-3-0.grafana.net/otlp";
        auth.authenticator = "basic_auth/grafana_cloud";

      };

      extensions = {
        "basic_auth/grafana_cloud".client_auth = {
          username_file = "${credentialsDirectory}/grafana-cloud-instance-id";
          password_file = "${credentialsDirectory}/grafana-cloud-api-token";
        };

        file_storage = {
          directory = "/var/lib/opentelemetry-collector/storage";
          create_directory = true;
        };
      };

      service = {
        pipelines = {
          logs = {
            receivers = [ "journald/services" ];
            processors = [
              "resourcedetection"
              "groupbyattrs/systemd_unit_to_resource"
              "resource/service_name_from_journald_unit"
              "batch"
            ];
            exporters = [ "otlp_http" ];
          };

          metrics = {
            receivers = [
              "host_metrics"
              "systemd"
            ];
            processors = [
              "resourcedetection"
              "resource/service_name_from_systemd_unit"
              "batch"
            ];
            exporters = [
              "otlp_http"
            ];
          };

        };

        extensions = [
          "basic_auth/grafana_cloud"
          "file_storage"
        ];
      };
    };
  };

  systemd.services.opentelemetry-collector.serviceConfig.LoadCredential = [
    "grafana-cloud-instance-id:${config.age.secrets.grafana-cloud-instance-id.path}"
    "grafana-cloud-api-token:${config.age.secrets.grafana-cloud-api-token.path}"
  ];
}
