{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf mkOption types;

  cfg = config.netsec.zapret;
  strategy = strategies.${cfg.strategy};

  flowseal = pkgs.fetchFromGitHub {
    owner = "Flowseal";
    repo = "zapret-discord-youtube";
    tag = "2.0.0";
    hash = "sha256-DBiGKOIH7zFetN12WB/MGiF6ipG8+EdliKkWzDBC83w=";
  };

  profile = priority: parameters: { inherit priority parameters; };

  strategies = {
    strat_1 = {
      # EXP
      files = [
        "zapret-lib"
        "zapret-antidpi"
      ];

      extraOptions = [
        "--bind-fix4"

        "--blob=zero4:0x00000000"
        "--blob=quic_google:@${flowseal}/bin/quic_initial_www_google_com.bin"
        "--blob=tls_google:@${flowseal}/bin/tls_clienthello_www_google_com.bin"
        "--blob=tls_google2:@${flowseal}/bin/tls_clienthello_www_google_com_2.bin"
        "--blob=stun2:@${flowseal}/bin/stun2.bin"
        "--blob=quic_google2:@${flowseal}/bin/quic_initial_www_google_com_2.bin"
        "--blob=quic_google3:@${flowseal}/bin/quic_initial_www_google_com_3.bin"
        "--blob=tls_sferum:@${flowseal}/bin/tls_clienthello_www_sferum_ru.bin"
      ];

      profiles = {
        domain-quic = profile 10 [
          "--filter-l7=quic"
          "--payload=quic_initial"
          "--lua-desync=fake:blob=quic_google2:repeats=4:ip_id=zero"
          "--lua-desync=fake:blob=quic_google3:repeats=1:ip_id=zero"
          "--lua-desync=send:repeats=1:dir=out:ip_id=zero"
          "--hostlist=${flowseal}/lists/list-general.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        discord-voice = profile 20 [
          "--filter-udp=19294-19344,50000-50100"
          "--filter-l7=discord,stun,unknown"

          "--out-range=a"
          "--payload=discord_ip_discovery,stun"
          "--lua-desync=fake:blob=quic_google2:repeats=6"
          "--lua-desync=fake:blob=quic_google3:repeats=1"
          "--lua-desync=udplen:increment=32:min=1200:max=1300"

          "--out-range=-n4"
          "--payload=unknown"
          "--lua-desync=fake:blob=quic_google2:repeats=6"
          "--lua-desync=fake:blob=quic_google3:repeats=1"
          "--lua-desync=udplen:increment=32:min=1200:max=1300"
        ];

        discord-media = profile 30 [
          "--filter-tcp=2053,2083,2087,2096,8443"
          "--hostlist-domains=discord.media"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=tls_google:tcp_ts=-600000:repeats=8"
          "--lua-desync=multisplit:pos=1:seqovl=681:seqovl_pattern=tls_google"
        ];

        googlevideo = profile 40 [
          "--filter-tcp=443"
          "--hostlist-domains=googlevideo.com"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=zero4:tcp_ts=-600000:ip_id=zero:repeats=11"
          "--lua-desync=fake:blob=tls_sferum:tls_mod=rnd,dupsid,sni=www.google.com:tcp_ts=-600000:repeats=4"
          "--lua-desync=multisplit:pos=2,sld+2,midsld+2,endhost-3:seqovl=717:seqovl_pattern=tls_google2:ip_id=zero"
        ];

        youtube = profile 50 [
          "--filter-tcp=443"
          "--hostlist=${flowseal}/lists/list-google.txt"
          "--payload=tls_client_hello"
          "--lua-desync=hostfakesplit:host=www.google.com:tcp_ts=-600000:ip_id=zero"
        ];

        domain-tls = profile 60 [
          "--filter-tcp=80,443"
          "--payload=tls_client_hello,http_req"
          "--lua-desync=fake:blob=tls_sferum:tcp_ts=-600000:repeats=4"
          "--lua-desync=multisplit:pos=1:seqovl=480:seqovl_pattern=stun2"
          "--hostlist=${flowseal}/lists/list-general.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        ip-quic = profile 70 [
          "--filter-udp=443"
          "--payload=quic_initial"
          "--lua-desync=fake:blob=quic_google:repeats=11"
          "--ipset=${flowseal}/.service/ipset-service.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        ip-tls = profile 80 [
          "--filter-tcp=80,443,8443"
          "--hostlist-exclude-domains=fonts.googleapis.com"
          "--payload=tls_client_hello,http_req"
          "--lua-desync=fake:blob=tls_sferum:tcp_ts=-600000:repeats=4"
          "--lua-desync=multisplit:pos=1:seqovl=480:seqovl_pattern=stun2"
          "--ipset=${flowseal}/.service/ipset-service.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];
      };
    };

    strat_2 = {
      # ALT13
      files = [
        "zapret-lib"
        "zapret-antidpi"
        "${flowseal}/lua/quic-upgrade.lua"
      ];

      extraOptions = [
        "--bind-fix4"

        "--blob=zero4:0x00000000"
        "--blob=quic_google:@${flowseal}/bin/quic_initial_www_google_com.bin"
        "--blob=tls_google:@${flowseal}/bin/tls_clienthello_www_google_com.bin"
        "--blob=tls_google2:@${flowseal}/bin/tls_clienthello_www_google_com_2.bin"
        "--blob=stun2:@${flowseal}/bin/stun2.bin"
        "--blob=ACTIVE_DISCORD:@${flowseal}/bin/ACTIVE_DISCORD_UDP.bin"
        "--blob=tls_sochi_park:@${flowseal}/bin/tls_clienthello_sochi_park.bin"
      ];

      profiles = {
        domain-quic = profile 10 [
          "--filter-udp=443"
          "--payload=quic_initial"
          "--lua-desync=fake:blob=quic_google:repeats=5"
          "--lua-desync=quic_upgrade"
          "--hostlist=${flowseal}/lists/list-general.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        discord-voice = profile 20 [
          "--filter-udp=19294-19344,50000-50100"
          "--filter-l7=discord,stun"
          "--payload=discord_ip_discovery,stun"
          "--lua-desync=fake:blob=ACTIVE_DISCORD:repeats=5"
        ];

        discord-media = profile 30 [
          "--filter-tcp=2053,2083,2087,2096,8443"
          "--hostlist-domains=discord.media"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=tls_google:tcp_ts=-600000:repeats=7"
          "--lua-desync=multisplit:pos=1:seqovl=681:seqovl_pattern=tls_google"
        ];

        googlevideo = profile 40 [
          "--filter-tcp=443"
          "--hostlist-domains=googlevideo.com"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=zero4:tcp_ts=-600000:ip_id=zero:repeats=11"
          "--lua-desync=fake:blob=tls_sochi_park:tls_mod=rnd,dupsid,sni=www.google.com:tcp_ts=-600000:repeats=4"
          "--lua-desync=multisplit:pos=1,sld+2,midsld+2,endhost-3:seqovl=717:seqovl_pattern=tls_google2:ip_id=zero"
        ];

        youtube = profile 50 [
          "--filter-tcp=443"
          "--hostlist=${flowseal}/lists/list-google.txt"
          "--payload=tls_client_hello"
          "--lua-desync=hostfakesplit:host=www.google.com:midhost=midsld-1:tcp_ts=-600000:ip_id=zero:repeats=4"
        ];

        domain-tls = profile 60 [
          "--filter-tcp=80,443"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5"
          "--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5"
          "--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5"
          "--payload=http_req"
          "--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5"
          "--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5"
          "--hostlist=${flowseal}/lists/list-general.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        ip-quic = profile 70 [
          "--filter-udp=443"
          "--payload=quic_initial"
          "--lua-desync=fake:blob=quic_google:repeats=11"
          "--ipset=${flowseal}/.service/ipset-service.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];

        ip-tls = profile 80 [
          "--filter-tcp=80,443,8443"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5"
          "--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5"
          "--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5"
          "--payload=http_req"
          "--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5"
          "--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5"
          "--ipset=${flowseal}/.service/ipset-service.txt"
          "--hostlist-exclude=${flowseal}/lists/list-exclude.txt"
          "--ipset-exclude=${flowseal}/lists/ipset-exclude.txt"
        ];
      };
    };
  };
in
{
  options.netsec.zapret = {
    enable = lib.mkEnableOption "Zapret2 with Flowseal strategies";

    strategy = mkOption {
      type = types.enum (lib.attrNames strategies);
      default = "strat_2";
      description = "Zapret strategy to use.";
    };
  };

  config = mkIf cfg.enable {
    networking.hostFiles = [ "${flowseal}/.service/hosts" ];

    services.zapret2 = {
      enable = true;

      inherit (strategy) files extraOptions profiles;

      firewall = {
        tcpPorts = [
          80
          443
          2053
          2083
          2087
          2096
          8443
        ];
        udpPorts = [ 443 ] ++ lib.range 19294 19344 ++ lib.range 50000 50100;
      };
    };
  };
}
