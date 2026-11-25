{ config, pkgs, ... }:

{
  # Intel-Mikrocode-Update
  hardware.cpu.intel.updateMicrocode = true;

  # Standard-Governor energiesparend
  powerManagement.cpuFreqGovernor = "powersave";

  services.tlp = {
    enable = true;
    settings = {
      # --- CPU-Governor ---
      CPU_SCALING_GOVERNOR_ON_AC = "schedutil";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

      # Turbo-Boost im Akkubetrieb komplett aus
      CPU_BOOST_ON_AC = 1;
      CPU_BOOST_ON_BAT = 0;

      # HWP / EPP – der wichtigste Hebel bei deiner CPU
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "power";

      # Maximalleistung im Akkubetrieb deckeln (in % der HWP-Leistung)
      CPU_MAX_PERF_ON_AC = 100;
      CPU_MAX_PERF_ON_BAT = 50;
      CPU_MIN_PERF_ON_AC = 0;
      CPU_MIN_PERF_ON_BAT = 0;

      # Dynamischer Boost (Intel "Dynamic Tuning") im Akkubetrieb aus
      CPU_HWP_DYN_BOOST_ON_AC = 1;
      CPU_HWP_DYN_BOOST_ON_BAT = 0;

      # Plattform-Profil
      PLATFORM_PROFILE_ON_AC = "balanced";
      PLATFORM_PROFILE_ON_BAT = "low-power";

      # Scheduler stromsparender
      SCHED_POWERSAVE_ON_BAT = 1;

      # --- WLAN (dein AX210) ---
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "on";

      # --- Audio / USB ---
      SOUND_POWER_SAVE_ON_BAT = 1;
      USB_AUTOSUSPEND = 1;

      # --- Runtime Power Management (hilft auch der iGPU) ---
      RUNTIME_PM_ON_AC = "on";
      RUNTIME_PM_ON_BAT = "auto";
    };
  };

  services.thermald.enable = true;
}
