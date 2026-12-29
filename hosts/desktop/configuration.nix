{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  networking.hostName = "nixos";

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # The GTX 980 requires the proprietary module and the 580 driver branch.
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
    open = false;
    modesetting.enable = true;
    # Preserve video memory across sleep using NVIDIA's suspend/resume services.
    powerManagement.enable = true;
  };

  # Pause GNOME Shell while the GPU is suspending. If it keeps using the driver
  # during nvidia-suspend, the two can hang (Xid 158) and break the cursor.
  systemd.services.gnome-shell-pause = {
    description = "Pause GNOME Shell before NVIDIA suspend";
    before = [ "nvidia-suspend.service" "systemd-suspend.service" ];
    wantedBy = [ "systemd-suspend.service" ];
    serviceConfig = {
      Type = "oneshot";
      # The leading "-" ignores the error when no GNOME Shell is running.
      ExecStart = "-${pkgs.procps}/bin/pkill -STOP -x .gnome-shell-wr";
    };
  };
  systemd.services.gnome-shell-continue = {
    description = "Continue GNOME Shell after NVIDIA resume";
    after = [ "systemd-suspend.service" "nvidia-resume.service" ];
    wantedBy = [ "systemd-suspend.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "-${pkgs.procps}/bin/pkill -CONT -x .gnome-shell-wr";
    };
  };

  services.tailscale.enable = true;

  security.pki.certificateFiles = [
    ./certificates/caddy-local-root.crt
  ];
}
