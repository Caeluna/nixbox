{ inputs, ... }: {
  flake.modules.nixos.opencloud =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.opencloud;
      version = "9.2.0";
      csp = pkgs.writeText "csp.yaml" (builtins.toJSON { directives = cfg.csp; });
    in
    {
      options.my.opencloud = {
        domain = lib.mkOption {
          type = lib.types.str;
          default = "cloud.wheelhousemaris.com";
        };
        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/opencloud-oci";
        };
        network = lib.mkOption {
          type = lib.types.str;
          default = "opencloud";
          description = "Mạng Podman dùng chung";
        };
        runServices = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Dịch vụ OpenCloud chạy thêm (OC_ADD_RUN_SERVICES)";
        };
        csp = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf lib.types.str);
          description = "Content Security Policy, gộp từ nhiều module";
        };
      };

      config = {
        my.opencloud.csp = {
          child-src = [ "'self'" ];
          connect-src = [
            "'self'"
            "blob:"
            "https://raw.githubusercontent.com/opencloud-eu/awesome-apps/"
            "https://update.opencloud.eu/"
          ];
          default-src = [ "'none'" ];
          font-src = [ "'self'" ];
          frame-ancestors = [ "'self'" ];
          frame-src = [
            "'self'"
            "blob:"
            "https://embed.diagrams.net/"
          ];
          img-src = [
            "'self'"
            "data:"
            "blob:"
            "https://raw.githubusercontent.com/opencloud-eu/awesome-apps/"
          ];
          manifest-src = [ "'self'" ];
          media-src = [
            "'self'"
            "blob:"
          ];
          object-src = [
            "'self'"
            "blob:"
          ];
          script-src = [
            "'self'"
            "'unsafe-inline'"
          ];
          style-src = [
            "'self'"
            "'unsafe-inline'"
            "blob:"
          ];
          worker-src = [
            "'self'"
            "blob:"
          ];
        };

        systemd.tmpfiles.rules = [
          "d ${cfg.stateDir} 0755 root root -"
          "d ${cfg.stateDir}/config 0750 1000 1000 -"
          "d ${cfg.stateDir}/data 0750 1000 1000 -"
        ];

        virtualisation.podman = {
          enable = true;
          autoPrune.enable = true;
        };

        systemd.services.podman-network-opencloud = {
          path = [ config.virtualisation.podman.package ];
          script = "podman network create --ignore ${cfg.network}";
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          requiredBy = [ "podman-opencloud.service" ];
          before = [ "podman-opencloud.service" ];
        };

        virtualisation.oci-containers = {
          backend = "podman";
          containers.opencloud = {
            image = "docker.io/opencloudeu/opencloud-rolling:${version}";
            user = "1000:1000";
            entrypoint = "/bin/sh";
            cmd = [
              "-c"
              "opencloud init || true; exec opencloud server"
            ];
            ports = [ "127.0.0.1:9200:9200" ];
            volumes = [
              "${cfg.stateDir}/config:/etc/opencloud"
              "${cfg.stateDir}/data:/var/lib/opencloud"
              "${csp}:/etc/opencloud/csp.yaml:ro"
            ];
            environment = {
              IDM_ADMIN_PASSWORD = "ChangeMe";
              OC_URL = "https://${cfg.domain}";
              OC_INSECURE = "false";
              PROXY_TLS = "false";
              PROXY_HTTP_ADDR = "0.0.0.0:9200";
              PROXY_CSP_CONFIG_FILE_LOCATION = "/etc/opencloud/csp.yaml";
              OC_ADD_RUN_SERVICES = lib.mkIf (cfg.runServices != [ ]) (lib.concatStringsSep "," cfg.runServices);
            };
            extraOptions = [
              "--add-host=${cfg.domain}:host-gateway"
              "--network=${cfg.network}"
            ];
          };
        };

        services.caddy = {
          enable = true;
          virtualHosts.${cfg.domain}.extraConfig = ''
            reverse_proxy 127.0.0.1:9200
          '';
        };

        networking.firewall.allowedTCPPorts = [
          80
          443
        ];
      };
    };

  flake.modules.nixos.opencloud-onlyoffice =
    { config, pkgs, ... }:
    let
      cfg = config.my.opencloud;
      version = "10.0.0.1";
      officeDomain = "office.wheelhousemaris.com";

      mime = mime_type: extension: name: default_app: {
        inherit
          mime_type
          extension
          name
          default_app
          ;
        description = name;
        icon = "";
        allow_creation = default_app != "";
      };
      openxml = "application/vnd.openxmlformats-officedocument";
      odf = "application/vnd.oasis.opendocument";
      appRegistry = pkgs.writeText "app-registry.yaml" (
        builtins.toJSON {
          app_registry.mimetypes = [
            (mime "application/pdf" "pdf" "PDF" "")
            (mime "${openxml}.wordprocessingml.document" "docx" "Word" "OnlyOffice")
            (mime "${openxml}.spreadsheetml.sheet" "xlsx" "Excel" "OnlyOffice")
            (mime "${openxml}.presentationml.presentation" "pptx" "PowerPoint" "OnlyOffice")
            (mime "${odf}.text" "odt" "OpenDocument Text" "OnlyOffice")
            (mime "${odf}.spreadsheet" "ods" "OpenDocument Spreadsheet" "OnlyOffice")
            (mime "${odf}.presentation" "odp" "OpenDocument Presentation" "OnlyOffice")
          ];
        }
      );

      ipFilter = pkgs.writeText "local-production-linux.json" (
        builtins.toJSON {
          services.CoAuthoring.ipfilter.rules = [
            {
              address = "opencloud";
              allowed = true;
            }
            {
              address = "*";
              allowed = true;
            }
          ];
        }
      );
    in
    {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      my.opencloud = {
        runServices = [ "collaboration" ];
        csp = {
          frame-src = [ "https://${officeDomain}/" ];
          img-src = [ "https://${officeDomain}/" ];
        };
      };

      sops = {
        secrets."opencloud/onlyoffice_jwt".sopsFile = ../secrets/opencloud.yaml;
        templates."onlyoffice.env" = {
          content = ''
            JWT_SECRET=${config.sops.placeholder."opencloud/onlyoffice_jwt"}
          '';
          restartUnits = [ "podman-onlyoffice.service" ];
        };
      };

      systemd.tmpfiles.rules = [
        "d ${cfg.stateDir}/onlyoffice 0755 root root -"
      ];

      systemd.services.podman-network-opencloud = {
        requiredBy = [ "podman-onlyoffice.service" ];
        before = [ "podman-onlyoffice.service" ];
      };

      virtualisation.oci-containers.containers = {
        # phần bổ sung cho container opencloud
        opencloud = {
          dependsOn = [ "onlyoffice" ];
          volumes = [ "${appRegistry}:/etc/opencloud/app-registry.yaml:ro" ];
          environment = {
            COLLABORATION_HTTP_ADDR = "0.0.0.0:9300";
            COLLABORATION_WOPI_SRC = "http://opencloud:9300";
            COLLABORATION_APP_NAME = "OnlyOffice";
            COLLABORATION_APP_PRODUCT = "OnlyOffice";
            COLLABORATION_APP_ADDR = "https://${officeDomain}";
            COLLABORATION_APP_ICON = "https://${officeDomain}/web-apps/apps/documenteditor/main/resources/img/favicon.ico";
            COLLABORATION_APP_PROOF_DISABLE = "true";
          };
          extraOptions = [ "--add-host=${officeDomain}:host-gateway" ];
        };

        onlyoffice = {
          image = "docker.io/onlyoffice/documentserver:${version}";
          ports = [ "127.0.0.1:9980:80" ];
          volumes = [
            "${cfg.stateDir}/onlyoffice:/var/www/onlyoffice/Data"
            "${ipFilter}:/etc/onlyoffice/documentserver/local-production-linux.json:ro"
          ];
          environment = {
            WOPI_ENABLED = "true";
            ALLOW_PRIVATE_IP_ADDRESS = "true";
          };
          environmentFiles = [ config.sops.templates."onlyoffice.env".path ];
          extraOptions = [
            "--add-host=${officeDomain}:host-gateway"
            "--network=${cfg.network}"
          ];
        };
      };

      services.caddy.virtualHosts.${officeDomain}.extraConfig = ''
        reverse_proxy 127.0.0.1:9980
      '';
    };
}
