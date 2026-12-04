//! Checking whether a typed setup action is already done, and building the
//! command that does it.
//!
//! Every check only reads: `/etc/group`, `/etc/passwd`, `/etc/shells` (under
//! the system root) or `systemctl is-enabled`.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

use serde::Serialize;

use super::command::CommandSpec;
use crate::catalog::model::SetupAction;

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(tag = "state", content = "reason", rename_all = "snake_case")]
pub enum ActionState {
  /// Nothing to do.
  Done,
  /// Needs to be done.
  Needed,
  /// Can't be checked here; the reason says why.
  Unknown(String),
}

/// What the checks need to know about the machine.
#[derive(Clone)]
pub struct Context {
  pub root: PathBuf,
  pub user: String,
  /// Is systemd running? (Not inside most containers.)
  pub systemd: bool,
  /// A folder DotForge owns, where files for the system are prepared
  /// before one `sudo cp` puts them in place (login screen themes).
  pub stage: PathBuf,
}

/// The user DotForge runs as: `$USER`, or the answer of `id -un`.
pub fn current_user() -> Option<String> {
  if let Ok(user) = std::env::var("USER")
    && !user.is_empty()
  {
    return Some(user);
  }

  let output = Command::new("id").arg("-un").output().ok()?;
  let user = String::from_utf8_lossy(&output.stdout).trim().to_string();
  (!user.is_empty()).then_some(user)
}

pub fn check(action: &SetupAction, ctx: &Context) -> ActionState {
  match action {
    SetupAction::EnableService { service, user } => service_enabled(service, *user),
    SetupAction::AddUserToGroup { group } => {
      if group_members(&ctx.root, group).is_some_and(|members| members.contains(&ctx.user)) {
        ActionState::Done
      } else {
        ActionState::Needed
      }
    }
    SetupAction::SetDefaultShell { shell } => {
      if login_shell(&ctx.root, &ctx.user).as_deref() == Some(shell.as_str()) {
        ActionState::Done
      } else {
        ActionState::Needed
      }
    }
    SetupAction::SetLoginTheme { theme, .. } => {
      if !ctx.root.join(SDDM_THEMES).join(theme).is_dir() {
        return ActionState::Needed; // installed in this run
      }
      match login_files(action, &ctx.root) {
        Err(problem) => ActionState::Unknown(problem),
        Ok(files) => {
          let same = files
            .iter()
            .all(|(path, bytes)| fs::read(ctx.root.join(path)).is_ok_and(|now| now == *bytes));
          if same {
            ActionState::Done
          } else {
            ActionState::Needed
          }
        }
      }
    }
  }
}

const SDDM_THEMES: &str = "usr/share/sddm/themes";
const SDDM_CONF: &str = "etc/sddm.conf.d/50-dotforge.conf";
const LOGIN_BACKGROUNDS: &str = "usr/local/share/dotforge/login";

/// The files a login theme needs, as (path relative to /, contents):
/// SDDM's config choosing the theme, and, with a background or settings,
/// the theme's `.user` settings file and the background image.
fn login_files(action: &SetupAction, root: &Path) -> Result<Vec<(PathBuf, Vec<u8>)>, String> {
  let SetupAction::SetLoginTheme {
    theme,
    background_key,
    background_folder,
    greeter_settings,
    background,
    settings,
  } = action
  else {
    return Ok(Vec::new());
  };
  let mut sddm = String::from("# Written by DotForge (the profile's login screen).\n");
  if !greeter_settings.is_empty() {
    sddm.push_str("[General]\n");
    for (key, value) in greeter_settings {
      sddm.push_str(&format!("{key}={value}\n"));
    }
  }
  sddm.push_str(&format!("[Theme]\nCurrent={theme}\n"));
  let mut files = vec![(PathBuf::from(SDDM_CONF), sddm.into_bytes())];
  if background.is_none() && settings.is_empty() {
    return Ok(files);
  }

  let theme_dir = Path::new(SDDM_THEMES).join(theme);
  // Settings named `Section/key` go under `[Section]`; the rest under
  // `[General]`.
  let mut sections: BTreeMap<&str, Vec<String>> = BTreeMap::new();
  if let Some(background) = background {
    let source = Path::new(background);
    let bytes =
      fs::read(source).map_err(|e| format!("can't read the background {background}: {e}"))?;
    let name = source
      .file_name()
      .map(|n| n.to_string_lossy().to_string())
      .ok_or_else(|| format!("{background} is not a file"))?;
    let (target, value) = match background_folder {
      Some(folder) => (theme_dir.join(folder).join(&name), name.clone()),
      None => {
        let target = Path::new(LOGIN_BACKGROUNDS).join(&name);
        let value = format!("/{}", target.display());
        (target, value)
      }
    };
    let key = background_key.as_deref().unwrap_or("Background");
    let (section, key) = key.rsplit_once('/').unwrap_or(("General", key));
    sections
      .entry(section)
      .or_default()
      .push(format!("{key}=\"{value}\""));
    files.push((target, bytes));
  }
  for (key, value) in settings {
    let (section, key) = key.rsplit_once('/').unwrap_or(("General", key.as_str()));
    sections
      .entry(section)
      .or_default()
      .push(format!("{key}=\"{value}\""));
  }
  let mut text = String::from("# Written by DotForge (the profile's login screen).\n");
  // [General] first, as before.
  for (section, lines) in sections
    .iter()
    .filter(|(s, _)| **s == "General")
    .chain(sections.iter().filter(|(s, _)| **s != "General"))
  {
    text.push_str(&format!("[{section}]\n"));
    for line in lines {
      text.push_str(line);
      text.push('\n');
    }
  }
  let config = theme_config_file(&root.join(&theme_dir));
  files.push((theme_dir.join(format!("{config}.user")), text.into_bytes()));
  Ok(files)
}

/// The settings file a theme reads: `ConfigFile=` in its metadata.desktop,
/// or `theme.conf`. SDDM reads `<that file>.user` on top of it.
fn theme_config_file(theme_dir: &Path) -> String {
  fs::read_to_string(theme_dir.join("metadata.desktop"))
    .ok()
    .and_then(|text| {
      text.lines().find_map(|line| {
        line
          .trim()
          .strip_prefix("ConfigFile=")
          .map(|v| v.trim().to_string())
      })
    })
    .filter(|v| !v.is_empty() && !v.contains(".."))
    .unwrap_or_else(|| "theme.conf".into())
}

/// `true` when the running kernel's modules are gone from
/// `/usr/lib/modules`: an update in this run replaced the kernel. Services
/// that need kernel modules (Docker's networking) can't start until a
/// reboot then.
pub fn kernel_replaced(root: &Path) -> bool {
  let Ok(release) = fs::read_to_string("/proc/sys/kernel/osrelease") else {
    return false;
  };
  let release = release.trim();
  !release.is_empty()
    && root.join("usr/lib/modules").is_dir()
    && !root.join("usr/lib/modules").join(release).exists()
}

/// The command that performs `action`.
pub fn command_for(action: &SetupAction, ctx: &Context) -> CommandSpec {
  match action {
    SetupAction::EnableService {
      service,
      user: false,
    } => {
      let mut flags = vec!["enable"];
      // Starting needs a running systemd; enabling works without it.
      if ctx.systemd {
        flags.push("--now");
      }
      CommandSpec::sudo("systemctl", flags, std::slice::from_ref(service))
    }
    SetupAction::EnableService {
      service,
      user: true,
    } => CommandSpec::user(
      "systemctl",
      ["--user", "enable", "--now"],
      std::slice::from_ref(service),
    ),
    SetupAction::AddUserToGroup { group } => {
      CommandSpec::sudo("usermod", ["-aG"], &[group.clone(), ctx.user.clone()])
    }
    SetupAction::SetDefaultShell { shell } => {
      CommandSpec::sudo("usermod", ["--shell"], &[shell.clone(), ctx.user.clone()])
    }
    // The files are prepared in the stage folder right before (precheck),
    // then copied into place in one step.
    SetupAction::SetLoginTheme { .. } => CommandSpec::sudo(
      "cp",
      ["-r", "--no-preserve=mode,ownership"],
      &[
        format!("{}/.", ctx.stage.display()),
        format!("{}/", ctx.root.display().to_string().trim_end_matches('/')),
      ],
    ),
  }
}

/// Checks that must pass right before running an action, because they can
/// only be true after the packages are installed.
pub fn precheck(action: &SetupAction, ctx: &Context) -> Result<(), String> {
  if let SetupAction::SetLoginTheme { theme, .. } = action {
    if !ctx.root.join(SDDM_THEMES).join(theme).is_dir() {
      return Err(format!(
        "the login theme '{theme}' isn't installed (no /{SDDM_THEMES}/{theme})"
      ));
    }
    let files = login_files(action, &ctx.root)?;
    let fail = |e: std::io::Error| format!("can't prepare the login theme files: {e}");
    if ctx.stage.exists() {
      fs::remove_dir_all(&ctx.stage).map_err(fail)?;
    }
    for (path, bytes) in files {
      let staged = ctx.stage.join(path);
      if let Some(parent) = staged.parent() {
        fs::create_dir_all(parent).map_err(fail)?;
      }
      fs::write(staged, bytes).map_err(fail)?;
    }
  }
  if let SetupAction::SetDefaultShell { shell } = action {
    let listed = fs::read_to_string(ctx.root.join("etc/shells"))
      .map(|text| text.lines().any(|line| line.trim() == shell))
      .unwrap_or(false);
    if !listed {
      return Err(format!(
        "{shell} is not listed in /etc/shells, so it can't be your login shell"
      ));
    }
  }
  Ok(())
}

/// A note shown after the action ran, if it needs one.
pub fn after_note(action: &SetupAction) -> Option<&'static str> {
  match action {
    SetupAction::AddUserToGroup { .. } | SetupAction::SetDefaultShell { .. } => {
      Some("log out and back in for this to take effect")
    }
    SetupAction::SetLoginTheme { .. } => Some("you'll see it the next time the login screen shows"),
    SetupAction::EnableService { .. } => None,
  }
}

pub(crate) fn service_enabled(service: &str, user: bool) -> ActionState {
  let mut command = Command::new("systemctl");
  if user {
    command.arg("--user");
  }
  let output = command
    .args(["is-enabled", service])
    .stdin(Stdio::null())
    .stderr(Stdio::null())
    .output();

  match output {
    Err(_) => ActionState::Unknown("systemctl was not found".into()),
    Ok(output) => {
      let answer = String::from_utf8_lossy(&output.stdout).trim().to_string();
      if matches!(
        answer.as_str(),
        "enabled" | "enabled-runtime" | "alias" | "static"
      ) {
        ActionState::Done
      } else {
        ActionState::Needed
      }
    }
  }
}

/// Members of a group listed in `<root>/etc/group` (`name:x:gid:a,b,c`).
pub fn group_members(root: &Path, group: &str) -> Option<Vec<String>> {
  let text = fs::read_to_string(root.join("etc/group")).ok()?;
  text.lines().find_map(|line| {
    let mut fields = line.split(':');
    (fields.next()? == group).then(|| {
      fields
        .nth(2)
        .unwrap_or("")
        .split(',')
        .filter(|m| !m.is_empty())
        .map(str::to_string)
        .collect()
    })
  })
}

/// The login shell of `user` in `<root>/etc/passwd` (7th field).
pub fn login_shell(root: &Path, user: &str) -> Option<String> {
  let text = fs::read_to_string(root.join("etc/passwd")).ok()?;
  text.lines().find_map(|line| {
    let fields: Vec<&str> = line.split(':').collect();
    (fields.first() == Some(&user) && fields.len() >= 7).then(|| fields[6].to_string())
  })
}

#[cfg(test)]
mod tests {
  use super::*;

  fn ctx(root: &Path) -> Context {
    Context {
      root: root.to_path_buf(),
      user: "luky".into(),
      systemd: true,
      stage: root.join("stage"),
    }
  }

  fn fake_etc() -> tempfile::TempDir {
    let root = tempfile::tempdir().unwrap();
    fs::create_dir_all(root.path().join("etc")).unwrap();
    fs::write(
      root.path().join("etc/group"),
      "wheel:x:998:luky\ndocker:x:970:\nvideo:x:985:other,luky\n",
    )
    .unwrap();
    fs::write(
      root.path().join("etc/passwd"),
      "root:x:0:0::/root:/bin/bash\nluky:x:1000:1000::/home/luky:/bin/bash\n",
    )
    .unwrap();
    fs::write(root.path().join("etc/shells"), "/bin/sh\n/bin/bash\n").unwrap();
    root
  }

  #[test]
  fn group_checks() {
    let root = fake_etc();
    let ctx = ctx(root.path());
    let add = |group: &str| SetupAction::AddUserToGroup {
      group: group.into(),
    };

    assert_eq!(check(&add("video"), &ctx), ActionState::Done);
    assert_eq!(check(&add("docker"), &ctx), ActionState::Needed);
    assert_eq!(check(&add("missing"), &ctx), ActionState::Needed);
    assert_eq!(
      command_for(&add("docker"), &ctx).to_string(),
      "sudo usermod -aG docker luky"
    );
  }

  #[test]
  fn shell_checks() {
    let root = fake_etc();
    let ctx = ctx(root.path());
    let bash = SetupAction::SetDefaultShell {
      shell: "/bin/bash".into(),
    };
    let zsh = SetupAction::SetDefaultShell {
      shell: "/usr/bin/zsh".into(),
    };

    assert_eq!(check(&bash, &ctx), ActionState::Done);
    assert_eq!(check(&zsh, &ctx), ActionState::Needed);
    assert!(precheck(&zsh, &ctx).unwrap_err().contains("/etc/shells"));
    assert!(precheck(&bash, &ctx).is_ok());
    assert_eq!(
      command_for(&zsh, &ctx).to_string(),
      "sudo usermod --shell /usr/bin/zsh luky"
    );
  }

  #[test]
  fn service_commands() {
    let root = fake_etc();
    let mut ctx = ctx(root.path());
    let system = SetupAction::EnableService {
      service: "sddm.service".into(),
      user: false,
    };
    let user = SetupAction::EnableService {
      service: "pipewire.socket".into(),
      user: true,
    };

    assert_eq!(
      command_for(&system, &ctx).to_string(),
      "sudo systemctl enable --now sddm.service"
    );
    assert_eq!(
      command_for(&user, &ctx).to_string(),
      "systemctl --user enable --now pipewire.socket"
    );

    ctx.systemd = false;
    assert_eq!(
      command_for(&system, &ctx).to_string(),
      "sudo systemctl enable sddm.service"
    );
  }

  #[test]
  fn login_files_use_the_themes_background_key() {
    let root = tempfile::tempdir().unwrap();
    let theme_dir = root.path().join(SDDM_THEMES).join("minimal");
    fs::create_dir_all(&theme_dir).unwrap();
    fs::write(
      theme_dir.join("metadata.desktop"),
      "[SddmGreeterTheme]\nConfigFile=theme.conf\n",
    )
    .unwrap();
    let picture = root.path().join("wall.jpg");
    fs::write(&picture, b"jpg").unwrap();
    let action = |key: Option<&str>| SetupAction::SetLoginTheme {
      theme: "minimal".into(),
      background_key: key.map(String::from),
      background_folder: None,
      greeter_settings: BTreeMap::new(),
      background: Some(picture.display().to_string()),
      settings: [("font".to_string(), "Mono".to_string())].into(),
    };
    let settings_text = |action: &SetupAction| {
      let files = login_files(action, root.path()).unwrap();
      let (_, bytes) = files
        .iter()
        .find(|(path, _)| path.ends_with("theme.conf.user"))
        .expect("a settings file");
      String::from_utf8(bytes.clone()).unwrap()
    };
    let default = settings_text(&action(None));
    assert!(
      default.contains("Background=\"/usr/local/share/dotforge/login/wall.jpg\""),
      "{default}"
    );
    let lower = settings_text(&action(Some("background")));
    assert!(
      lower.contains("\nbackground=\"/usr/local/share/dotforge/login/wall.jpg\""),
      "{lower}"
    );
    assert!(lower.contains("font=\"Mono\""), "{lower}");
  }

  #[test]
  fn login_files_put_sections_and_a_theme_folder_background() {
    let root = tempfile::tempdir().unwrap();
    let theme_dir = root.path().join(SDDM_THEMES).join("silent");
    fs::create_dir_all(&theme_dir).unwrap();
    fs::write(
      theme_dir.join("metadata.desktop"),
      "[SddmGreeterTheme]\nConfigFile=configs/default.conf\n",
    )
    .unwrap();
    let picture = root.path().join("mountains.jpg");
    fs::write(&picture, b"jpg").unwrap();
    let action = SetupAction::SetLoginTheme {
      theme: "silent".into(),
      background_key: Some("LoginScreen/background".into()),
      background_folder: Some("backgrounds".into()),
      greeter_settings: [("InputMethod".to_string(), "qtvirtualkeyboard".to_string())].into(),
      background: Some(picture.display().to_string()),
      settings: [
        ("LoginScreen/blur".to_string(), "64".to_string()),
        (
          "LoginScreen.LoginArea.Avatar/active-size".to_string(),
          "150".to_string(),
        ),
      ]
      .into(),
    };
    let files = login_files(&action, root.path()).unwrap();
    let text = |end: &str| {
      let (_, bytes) = files.iter().find(|(p, _)| p.ends_with(end)).expect(end);
      String::from_utf8(bytes.clone()).unwrap()
    };
    let sddm = text("50-dotforge.conf");
    assert!(
      sddm.contains("[General]\nInputMethod=qtvirtualkeyboard\n[Theme]\nCurrent=silent\n"),
      "{sddm}"
    );
    let user = text("configs/default.conf.user");
    assert!(
      user.contains("[LoginScreen]\nbackground=\"mountains.jpg\"\nblur=\"64\"\n"),
      "{user}"
    );
    assert!(
      user.contains("[LoginScreen.LoginArea.Avatar]\nactive-size=\"150\"\n"),
      "{user}"
    );
    assert!(!user.contains("[General]"), "{user}");
    assert!(
      files
        .iter()
        .any(|(p, _)| p.ends_with("usr/share/sddm/themes/silent/backgrounds/mountains.jpg"))
    );
  }

  #[test]
  fn a_missing_modules_folder_for_the_running_kernel_means_it_was_replaced() {
    let Ok(release) = fs::read_to_string("/proc/sys/kernel/osrelease") else {
      return;
    };
    let root = tempfile::tempdir().unwrap();
    // No /usr/lib/modules at all (a container): nothing to say.
    assert!(!kernel_replaced(root.path()));
    let modules = root.path().join("usr/lib/modules");
    fs::create_dir_all(modules.join("0.0.1-other")).unwrap();
    assert!(kernel_replaced(root.path()));
    fs::create_dir_all(modules.join(release.trim())).unwrap();
    assert!(!kernel_replaced(root.path()));
  }
}
