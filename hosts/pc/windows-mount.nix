{ ... }:
{
  # Windows-Systempartition (C:) unter /mnt/windows.
  # nofail + kurzer Timeout: das System startet auch, wenn das Mounten scheitert
  # (z.B. Windows-Schnellstart/Ruhezustand hat die Partition als "dirty" markiert).
  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-uuid/9A34F0EA34F0C9F1";
    fsType = "ntfs3";
    options = [
      "uid=1000"
      "gid=100"
      "umask=022"
      "windows_names"
      "nofail"
      "x-systemd.device-timeout=5s"
    ];
  };
}
