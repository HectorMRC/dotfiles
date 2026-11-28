{
  home.shellAliases = {
    gc = "sudo nix-collect-garbage -d";
    cheatsheet = ''
      echo "Bluetooth"
      echo "  systemctl [status|start|stop] bluetooth"
      echo "  bluetoothctl"
      echo "Network"
      echo "  nmcli connection show"
      echo "  nmcli device wifi connect \"<wifi name>\" [password \"<password>\"]"
      echo "Firmware"
      echo "  fwupdmgr update"
    '';
  };
}
