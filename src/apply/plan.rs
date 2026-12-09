//! Building the plan: everything `apply` would do, worked out before
//! anything is changed. `--dry-run` shows exactly this.

use std::collections::BTreeSet;

use serde::Serialize;

use super::checks::{self, ActionState, Context};
use super::command::CommandSpec;
use super::links::{LinkStep, UnlinkStep};
use super::state::ProfileState;
use crate::catalog::model::SetupAction;
use crate::system::compare::{Comparison, Status};
use crate::system::host::Host;
use crate::validation::Issue;

#[derive(Debug, Clone, Serialize)]
pub struct Plan {
  pub profile: String,
  pub file: String,
  /// Your home folder, for showing paths as `~/...`.
  #[serde(skip)]
  pub home: String,
  pub host: String,
  /// Entries that are already fully installed.
  pub already_installed: Vec<String>,
  /// Repositories to turn on before installing (e.g. `multilib` for
  /// Steam); `packages` holds the repository names.
  #[serde(skip_serializing_if = "Option::is_none")]
  pub repositories: Option<PackageStep>,
  pub install: Option<PackageStep>,
  pub aur: Option<PackageStep>,
  pub setup: Vec<SetupStep>,
  /// Entries DotForge managed for this profile that the profile no longer
  /// has.
  pub dropped: Vec<DroppedEntry>,
  /// The profile's own scripts, in profile order.
  pub scripts: Vec<ScriptStep>,
  /// Config files and assets linked from the profile folder.
  pub links: Vec<LinkStep>,
  /// Links DotForge made earlier that the profile no longer has.
  pub unlinks: Vec<UnlinkStep>,
  pub notes: Vec<Issue>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ScriptStep {
  /// As written in the profile, e.g. `scripts/tweaks.sh`.
  pub path: String,
  /// `new`, `changed` or `unchanged` (already ran with these contents).
  pub status: &'static str,
  pub sha256: String,
  pub lines: usize,
  /// The command, if the script would run.
  pub command: Option<CommandSpec>,
}

impl ScriptStep {
  pub fn wants_to_run(&self) -> bool {
    self.command.is_some()
  }
}

#[derive(Debug, Clone, Serialize)]
pub struct PackageStep {
  pub packages: Vec<String>,
  /// The entries these packages belong to.
  pub entries: Vec<String>,
  /// `None` when it can't run, e.g. AUR packages without an AUR helper.
  pub command: Option<CommandSpec>,
  pub problem: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct SetupStep {
  pub entry: String,
  pub action: SetupAction,
  pub description: String,
  #[serde(flatten)]
  pub check: ActionState,
  /// The command, if the action still needs doing.
  pub command: Option<CommandSpec>,
}

#[derive(Debug, Clone, Serialize)]
pub struct DroppedEntry {
  pub id: String,
  /// The packages DotForge remembers for it that are still installed.
  pub still_installed: Vec<String>,
  /// The packages that would be uninstalled if you choose "remove": those
  /// still installed and not needed by anything else in the profile.
  pub removable: Vec<String>,
  pub installed_by_dotforge: bool,
  pub remove_command: Option<CommandSpec>,
}

impl Plan {
  /// Steps that change the system (not counting dropped entries, which are
  /// only changed if you say so).
  pub fn has_changes(&self) -> bool {
    self.repositories.is_some()
      || self.install.is_some()
      || self.aur.is_some()
      || self.setup.iter().any(|s| s.command.is_some())
      || self.links.iter().any(LinkStep::needs_change)
      || !self.unlinks.is_empty()
  }

  pub fn is_empty(&self) -> bool {
    !self.has_changes()
      && self.dropped.is_empty()
      && !self.scripts.iter().any(ScriptStep::wants_to_run)
  }
}

/// Adds the profile's custom scripts to the plan. Scripts were already
/// checked by validation (inside the profile folder, readable).
pub fn add_scripts(
  plan: &mut Plan,
  profile_dir: &std::path::Path,
  scripts: &[String],
  previous: Option<&ProfileState>,
) {
  use sha2::{Digest, Sha256};

  for path in scripts {
    let full = profile_dir.join(path);
    let contents = std::fs::read(&full).unwrap_or_default();
    let sha256: String = Sha256::digest(&contents)
      .iter()
      .map(|b| format!("{b:02x}"))
      .collect();
    let status = match previous.and_then(|p| p.scripts.get(path)) {
      None => "new",
      Some(old) if *old != sha256 => "changed",
      Some(_) => "unchanged",
    };
    let command = (status != "unchanged").then(|| {
      CommandSpec::user("bash", [], &[full.display().to_string()])
        .in_dir(&profile_dir.display().to_string())
    });

    plan.scripts.push(ScriptStep {
      path: path.clone(),
      status,
      sha256,
      lines: String::from_utf8_lossy(&contents).lines().count(),
      command,
    });
  }
}

pub fn build(
  comparison: &Comparison,
  host: &Host,
  ctx: &Context,
  previous: Option<&ProfileState>,
) -> Plan {
  let backend = host
    .backend
    .as_ref()
    .expect("apply only runs on supported systems");
  let mut notes = comparison.notes.clone();

  let mut repo_entries = Vec::new();
  let mut aur_entries = Vec::new();
  let mut already_installed = Vec::new();
  for entry in &comparison.entries {
    if entry.status == Status::Installed {
      already_installed.push(entry.id.clone());
    }
    if !entry.missing_packages.is_empty() {
      repo_entries.push(entry.id.clone());
    }
    if !entry.missing_aur.is_empty() {
      aur_entries.push(entry.id.clone());
    }
  }

  let packages = &comparison.to_install.packages;
  let repos = &comparison.to_install.repositories;
  let repositories = (!repos.is_empty()).then(|| PackageStep {
    packages: repos.clone(),
    entries: repo_entries.clone(),
    command: Some(enable_repositories_command(repos)),
    problem: None,
  });
  let install = (!packages.is_empty()).then(|| PackageStep {
    packages: packages.clone(),
    entries: repo_entries,
    command: Some(backend.install_command(packages)),
    problem: None,
  });

  let aur_packages = &comparison.to_install.aur;
  let aur = (!aur_packages.is_empty()).then(|| {
    let command = backend.aur_install_command(aur_packages);
    PackageStep {
      packages: aur_packages.clone(),
      entries: aur_entries,
      problem: command
        .is_none()
        .then(|| "no AUR helper found: install paru or yay first".to_string()),
      command,
    }
  });

  let setup = comparison
    .entries
    .iter()
    .flat_map(|entry| entry.setup.iter().map(move |action| (entry, action)))
    .map(|(entry, action)| {
      let check = checks::check(action, ctx);
      let command = match &check {
        ActionState::Done => None,
        ActionState::Needed => Some(checks::command_for(action, ctx)),
        ActionState::Unknown(_) => None,
      };
      SetupStep {
        entry: entry.id.clone(),
        action: action.clone(),
        description: action.to_string(),
        check,
        command,
      }
    })
    .collect::<Vec<SetupStep>>();

  notes.extend(network_conflicts(&setup, |service| {
    matches!(checks::service_enabled(service, false), ActionState::Done)
  }));

  // Packages the profile still needs must never be removed.
  let wanted: BTreeSet<&str> = comparison.entries.iter().map(|e| e.id.as_str()).collect();
  let mut needed_packages: BTreeSet<String> = BTreeSet::new();
  if let Some(previous) = previous {
    for (id, managed) in &previous.entries {
      if wanted.contains(id.as_str()) {
        needed_packages.extend(managed.packages.iter().chain(&managed.aur).cloned());
      }
    }
  }
  needed_packages.extend(packages.iter().cloned());
  needed_packages.extend(aur_packages.iter().cloned());

  let dropped = previous
    .map(|previous| {
      previous
        .entries
        .iter()
        .filter(|(id, _)| !wanted.contains(id.as_str()))
        .map(|(id, managed)| {
          let still_installed: Vec<String> = managed
            .packages
            .iter()
            .chain(&managed.aur)
            .filter(|package| backend.is_installed(package))
            .cloned()
            .collect();
          let removable: Vec<String> = still_installed
            .iter()
            .filter(|package| !needed_packages.contains(*package))
            .cloned()
            .collect();
          DroppedEntry {
            id: id.clone(),
            remove_command: (!removable.is_empty()).then(|| backend.remove_command(&removable)),
            still_installed,
            removable,
            installed_by_dotforge: managed.installed_by_dotforge,
          }
        })
        .collect()
    })
    .unwrap_or_default();

  if host.root != std::path::Path::new("/") {
    notes.push(Issue::warning(
      "DOTFORGE_SYSTEM_ROOT",
      format!(
        "checks read {} instead of /, but commands still change the real system",
        host.root.display()
      ),
    ));
  }

  Plan {
    profile: comparison.profile.clone(),
    file: comparison.file.clone(),
    home: String::new(),
    host: comparison.host.clone(),
    already_installed,
    repositories,
    install,
    aur,
    setup,
    dropped,
    scripts: Vec::new(),
    links: Vec::new(),
    unlinks: Vec::new(),
    notes,
  }
}

/// Turns on repositories that pacman.conf lists but has commented out (or
/// adds them), then updates the system, as Arch asks after enabling one.
/// Names were checked by the catalog validation (letters, digits, `-`).
fn enable_repositories_command(repositories: &[String]) -> CommandSpec {
  let mut script = String::from("set -e\n");
  for repo in repositories {
    script.push_str(&format!(
      "if grep -q '^#\\[{repo}\\]' /etc/pacman.conf; then\n  \
       sed -i '/^#\\[{repo}\\]$/{{s/^#//;n;s/^#Include/Include/}}' /etc/pacman.conf\n\
       elif ! grep -q '^\\[{repo}\\]' /etc/pacman.conf; then\n  \
       printf '\\n[{repo}]\\nInclude = /etc/pacman.d/mirrorlist\\n' >> /etc/pacman.conf\n\
       fi\n"
    ));
  }
  script.push_str("pacman -Syu --noconfirm");
  CommandSpec::sudo("sh", ["-c"], &[script])
}

/// Programs that each want to manage the network on their own. Two of them
/// at once give one connection two addresses and fight over routes and DNS.
const NETWORK_MANAGERS: [&str; 4] = [
  "NetworkManager.service",
  "systemd-networkd.service",
  "dhcpcd.service",
  "connman.service",
];

/// A warning when the plan turns on a network manager while another one is
/// already on. DotForge only warns: switching the network off is the user's call.
fn network_conflicts(setup: &[SetupStep], enabled: impl Fn(&str) -> bool) -> Vec<Issue> {
  let mut notes = Vec::new();
  for step in setup {
    let SetupAction::EnableService {
      service,
      user: false,
    } = &step.action
    else {
      continue;
    };
    if !NETWORK_MANAGERS.contains(&service.as_str()) || step.check != ActionState::Needed {
      continue;
    }
    for other in NETWORK_MANAGERS
      .iter()
      .filter(|other| **other != service.as_str())
    {
      if enabled(other) {
        notes.push(Issue::warning(
          format!("{} ({})", step.entry, service),
          format!(
            "{other} already manages your network. With both on, your connection can get two \
             addresses and drop out. After this apply, keep one of them, for example: \
             sudo systemctl disable --now {other}"
          ),
        ));
      }
    }
  }
  notes
}

#[cfg(test)]
mod network_tests {
  use super::*;

  fn step(service: &str, check: ActionState) -> SetupStep {
    SetupStep {
      entry: "networkmanager".into(),
      action: SetupAction::EnableService {
        service: service.into(),
        user: false,
      },
      description: String::new(),
      check,
      command: None,
    }
  }

  #[test]
  fn turning_on_networkmanager_next_to_networkd_warns() {
    let setup = [step("NetworkManager.service", ActionState::Needed)];
    let notes = network_conflicts(&setup, |s| s == "systemd-networkd.service");
    assert_eq!(notes.len(), 1);
    assert!(
      notes[0]
        .message
        .contains("disable --now systemd-networkd.service")
    );
  }

  #[test]
  fn no_warning_when_nothing_else_runs_or_it_is_already_on() {
    let needed = [step("NetworkManager.service", ActionState::Needed)];
    assert!(network_conflicts(&needed, |_| false).is_empty());
    let done = [step("NetworkManager.service", ActionState::Done)];
    assert!(network_conflicts(&done, |_| true).is_empty());
  }

  #[test]
  fn turning_on_a_repository_uncomments_it_or_adds_it() {
    let command = enable_repositories_command(&["multilib".to_string()]);
    let script = &command.args[1];
    let root = tempfile::tempdir().unwrap();
    let conf = root.path().join("pacman.conf");
    let run = |text: &str| {
      std::fs::write(&conf, text).unwrap();
      let script = script
        .replace("/etc/pacman.conf", &conf.display().to_string())
        .replace("pacman -Syu --noconfirm", "true");
      let ok = std::process::Command::new("sh")
        .args(["-c", &script])
        .status()
        .unwrap()
        .success();
      assert!(ok);
      std::fs::read_to_string(&conf).unwrap()
    };
    let commented = run(
      "[extra]\nInclude = /etc/pacman.d/mirrorlist\n\n#[multilib]\n#Include = /etc/pacman.d/mirrorlist\n",
    );
    assert!(
      commented.contains("\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n"),
      "{commented}"
    );
    // Only the [multilib] line and the Include right after it: the
    // commented example repository below must stay commented, also when
    // the Include was already uncommented.
    let example = "\n# An example of a custom package repository.  See the pacman manual page for\n# tips on creating your own repositories.\n#[custom]\n#SigLevel = Optional TrustAll\n#Server = file:///home/custompkgs\n";
    let default_tail = run(&format!(
      "#[multilib-testing]\n#Include = /etc/pacman.d/mirrorlist\n\n#[multilib]\n#Include = /etc/pacman.d/mirrorlist\n{example}"
    ));
    assert_eq!(
      default_tail,
      format!(
        "#[multilib-testing]\n#Include = /etc/pacman.d/mirrorlist\n\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n{example}"
      )
    );
    let half_on = run(&format!(
      "#[multilib]\nInclude = /etc/pacman.d/mirrorlist\n{example}"
    ));
    assert_eq!(
      half_on,
      format!("[multilib]\nInclude = /etc/pacman.d/mirrorlist\n{example}")
    );
    let missing = run("[extra]\nInclude = /etc/pacman.d/mirrorlist\n");
    assert!(
      missing.ends_with("\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n"),
      "{missing}"
    );
    let on = run("[multilib]\nInclude = x\n");
    assert_eq!(on, "[multilib]\nInclude = x\n");
    assert!(command.sudo);
    assert!(script.ends_with("pacman -Syu --noconfirm"));
  }
}
