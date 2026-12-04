//! Config files and assets: linking them from the profile folder into your
//! home folder.
//!
//! The files in the profile are the originals. Their destinations become
//! symlinks pointing back at them, so the profile folder is the one place
//! where every config is edited.
//!
//! ```text
//! profiles/desktop/
//! ├── config/
//! │   ├── hyprland/     -> ~/.config/hypr        (the catalog says where)
//! │   ├── kitty/        -> ~/.config/kitty
//! │   └── home/         -> mirrors ~, file by file (e.g. home/.zshrc -> ~/.zshrc)
//! └── assets/
//!     ├── wallpapers/   -> ~/.local/share/dotforge/wallpapers
//!     ├── fonts/        -> ~/.local/share/fonts/dotforge
//!     ├── icons/<name>/ -> ~/.local/share/icons/<name>
//!     └── cursors/<name>/ -> ~/.local/share/icons/<name>
//! ```

use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::path::{Path, PathBuf};

use serde::Serialize;

use super::state::ProfileState;
use crate::catalog::catalog::Catalog;
use crate::validation::Issue;

/// One link DotForge wants: `target` (in your home) pointing at `source`
/// (in the profile).
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Wanted {
  /// `config`, `home`, `asset` or `adopt` (an app's config that isn't in
  /// the profile yet: DotForge moves it in, or starts a new one).
  pub kind: &'static str,
  /// What it is, e.g. `hyprland`, `.zshrc` or `wallpapers`.
  pub label: String,
  pub source: PathBuf,
  pub target: PathBuf,
  /// For `adopt`: the default config the package ships, if any.
  #[serde(skip_serializing_if = "Option::is_none")]
  pub defaults: Option<PathBuf>,
}

/// Works out every link the profile folder asks for, and any problems
/// with it. Only reads the profile folder; doesn't look at your home.
///
/// `wanted_ids` are the catalog IDs the profile installs (with their
/// dependencies): only their config folders are linked.
pub fn collect(
  profile_dir: &Path,
  wanted_ids: &BTreeSet<String>,
  catalog: &Catalog,
  home: &Path,
) -> (Vec<Wanted>, Vec<Issue>) {
  let mut links = Vec::new();
  let mut issues = Vec::new();

  // config/
  for (name, path) in children(&profile_dir.join("config")) {
    let location = format!("config/{name}");
    if !path.is_dir() {
      issues.push(Issue::warning(
        location,
        "files directly in config/ are ignored; put them in config/<catalog id>/ or config/home/",
      ));
      continue;
    }

    // An empty folder (like the ones `profile create` makes) has nothing
    // to link. Linking it would hide your real config behind an empty one.
    if is_empty_dir(&path) {
      continue;
    }

    if name == "home" {
      for file in files_under(&path) {
        let relative = file.strip_prefix(&path).unwrap_or(&file).to_path_buf();
        links.push(Wanted {
          kind: "home",
          label: format!("~/{}", relative.display()),
          source: file.clone(),
          target: home.join(&relative),
          defaults: None,
        });
      }
      continue;
    }

    let Some(entry) = catalog.get(&name) else {
      let similar = catalog.similar_ids(&name);
      let tip = if similar.is_empty() {
        "; use a catalog ID, or config/home/ for files that belong to no catalog entry".to_string()
      } else {
        format!("; did you mean '{}'?", similar.join("', '"))
      };
      issues.push(Issue::error(
        location,
        format!("there is no catalog entry '{name}'{tip}"),
      ));
      continue;
    };
    let Some(configuration) = &entry.configuration else {
      issues.push(Issue::error(
        location,
        format!(
          "the catalog doesn't know where '{name}' keeps its config; put these files in config/home/ instead"
        ),
      ));
      continue;
    };
    if !wanted_ids.contains(&name) {
      issues.push(Issue::warning(
        location,
        format!("'{name}' is not in the profile, so this config is not linked"),
      ));
      continue;
    }

    links.push(Wanted {
      kind: "config",
      label: name.clone(),
      source: path.clone(),
      target: expand_home(&configuration.directory, home),
      defaults: None,
    });
  }

  // assets/
  for (name, path) in children(&profile_dir.join("assets")) {
    let location = format!("assets/{name}");
    if !path.is_dir() {
      issues.push(Issue::warning(
        location,
        "files directly in assets/ are ignored",
      ));
      continue;
    }
    if is_empty_dir(&path) {
      continue;
    }
    let share = home.join(".local/share");
    match name.as_str() {
      "wallpapers" => links.push(asset(
        "wallpapers",
        &path,
        share.join("dotforge/wallpapers"),
      )),
      "fonts" => links.push(asset("fonts", &path, share.join("fonts/dotforge"))),
      "icons" | "cursors" => {
        for (theme, theme_path) in children(&path) {
          if theme_path.is_dir() {
            if is_empty_dir(&theme_path) {
              continue;
            }
            links.push(asset(
              &format!("{name}/{theme}"),
              &theme_path,
              share.join("icons").join(&theme),
            ));
          } else {
            issues.push(Issue::warning(
              format!("{location}/{theme}"),
              format!("each theme in assets/{name}/ must be a folder"),
            ));
          }
        }
      }
      _ => issues.push(Issue::warning(
        location,
        "unknown kind of asset; use wallpapers, fonts, icons or cursors",
      )),
    }
  }

  issues.extend(conflicts(&links));
  (links, issues)
}

/// The catalog IDs a profile installs, with everything they depend on.
pub fn profile_ids(
  profile: &crate::profile::model::Profile,
  catalog: &Catalog,
) -> BTreeSet<String> {
  let wanted = crate::system::compare::wanted_ids(profile);
  let roots: Vec<&str> = wanted.iter().map(|(_, id)| id.as_str()).collect();
  match crate::catalog::resolve::install_order(catalog, &roots) {
    Ok(order) => order.into_iter().collect(),
    Err(_) => roots.iter().map(|id| id.to_string()).collect(),
  }
}

/// Only the problems: what `profile validate` reports about config/ and
/// assets/.
pub fn check(
  profile: &crate::profile::model::Profile,
  profile_dir: &Path,
  catalog: &Catalog,
) -> Vec<Issue> {
  let home = crate::paths::home_dir().unwrap_or_else(|_| PathBuf::from("/home/you"));
  collect(profile_dir, &profile_ids(profile, catalog), catalog, &home).1
}

/// Configs of the profile's apps that the profile doesn't have yet. Each
/// one is adopted: moved into `config/<id>/` and linked back, or, when the
/// app has no config yet, started from the package's default (or empty),
/// so the app writes its config into the profile.
///
/// `existing` are the links the profile folder already asks for: an app
/// whose config place overlaps one of them is left alone.
pub fn adoptions(
  profile_dir: &Path,
  wanted_ids: &BTreeSet<String>,
  catalog: &Catalog,
  home: &Path,
  existing: &[Wanted],
) -> Vec<Wanted> {
  let mut adopt = Vec::new();
  for id in wanted_ids {
    let Some(entry) = catalog.get(id) else {
      continue;
    };
    let Some(configuration) = &entry.configuration else {
      continue;
    };
    let source = profile_dir.join("config").join(id);
    if source.is_dir() && !is_empty_dir(&source) {
      continue; // the profile has its own config: linked by `collect`
    }
    let target = expand_home(&configuration.directory, home);
    let overlaps = existing
      .iter()
      .any(|l| l.target.starts_with(&target) || target.starts_with(&l.target));
    if overlaps {
      continue;
    }
    adopt.push(Wanted {
      kind: "adopt",
      label: id.clone(),
      source,
      target,
      defaults: configuration.defaults.as_ref().map(PathBuf::from),
    });
  }
  adopt
}

fn asset(label: &str, source: &Path, target: PathBuf) -> Wanted {
  Wanted {
    kind: "asset",
    label: label.to_string(),
    source: source.to_path_buf(),
    target,
    defaults: None,
  }
}

/// Two links for the same place, or one inside the other (for example
/// `config/home/.config/hypr/x.conf` and `config/hyprland/`).
fn conflicts(links: &[Wanted]) -> Vec<Issue> {
  let mut issues = Vec::new();
  for (index, a) in links.iter().enumerate() {
    for b in &links[index + 1..] {
      let clash =
        a.target == b.target || a.target.starts_with(&b.target) || b.target.starts_with(&a.target);
      if clash {
        issues.push(Issue::error(
          "config",
          format!(
            "'{}' and '{}' both want {}; keep only one of them",
            a.label,
            b.label,
            a.target
              .display()
              .to_string()
              .min(b.target.display().to_string())
          ),
        ));
      }
    }
  }
  issues
}

/// What is at a link's destination right now.
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(tag = "state", rename_all = "snake_case")]
pub enum TargetState {
  /// Already a symlink to the profile: nothing to do.
  Linked,
  /// Nothing there yet.
  Create,
  /// Something else is there. It is moved to `backup` first.
  Replace { found: String, backup: String },
  /// Your existing config (`found`) is moved into the profile, then linked.
  Adopt { found: String },
  /// No config yet: the profile gets the package's default (`defaults`)
  /// or an empty folder, linked so the app writes into the profile.
  Start { defaults: Option<String> },
  /// Left alone, e.g. it's already a link managed by something else.
  Skip { reason: String },
}

#[derive(Debug, Clone, Serialize)]
pub struct LinkStep {
  #[serde(flatten)]
  pub link: Wanted,
  #[serde(flatten)]
  pub state: TargetState,
}

impl LinkStep {
  pub fn needs_change(&self) -> bool {
    !matches!(self.state, TargetState::Linked | TargetState::Skip { .. })
  }
}

/// A link DotForge made earlier that the profile no longer has.
#[derive(Debug, Clone, Serialize)]
pub struct UnlinkStep {
  pub target: PathBuf,
  pub source: PathBuf,
}

/// Looks at your home folder and decides what each link needs.
/// `backup_dir` is where anything in the way would be moved.
pub fn plan(
  links: Vec<Wanted>,
  home: &Path,
  backup_dir: &Path,
  previous: Option<&ProfileState>,
) -> (Vec<LinkStep>, Vec<UnlinkStep>) {
  let steps: Vec<LinkStep> = links
    .into_iter()
    .map(|link| {
      let state = target_state(&link, home, backup_dir);
      LinkStep { link, state }
    })
    .collect();

  let targets: BTreeSet<&Path> = steps.iter().map(|s| s.link.target.as_path()).collect();
  let unlinks = previous
    .map(|p| &p.links)
    .into_iter()
    .flatten()
    .filter(|(target, _)| !targets.contains(Path::new(target)))
    .filter(|(target, source)| points_to(Path::new(target), Path::new(source)))
    .map(|(target, source)| UnlinkStep {
      target: PathBuf::from(target),
      source: PathBuf::from(source),
    })
    .collect();

  (steps, unlinks)
}

fn target_state(link: &Wanted, home: &Path, backup_dir: &Path) -> TargetState {
  let Ok(meta) = fs::symlink_metadata(&link.target) else {
    if link.kind == "adopt" {
      return start_state(link);
    }
    return TargetState::Create;
  };

  if meta.file_type().is_symlink() && points_to(&link.target, &link.source) {
    // An adopted config folder that was deleted from the profile: start a
    // new one, so the link doesn't point at nothing.
    if link.kind == "adopt" && !link.source.exists() {
      return start_state(link);
    }
    return TargetState::Linked;
  }

  if link.kind == "adopt" {
    return if meta.file_type().is_symlink() {
      TargetState::Skip {
        reason: match fs::read_link(&link.target) {
          Ok(to) => format!(
            "it's a link to {} (managed by something else)",
            to.display()
          ),
          Err(_) => "it's a link managed by something else".into(),
        },
      }
    } else {
      TargetState::Adopt {
        found: if meta.is_dir() {
          "your folder"
        } else {
          "your file"
        }
        .into(),
      }
    };
  }

  let found = if meta.file_type().is_symlink() {
    match fs::read_link(&link.target) {
      Ok(to) => format!("a link to {}", to.display()),
      Err(_) => "a link".into(),
    }
  } else if meta.is_dir() {
    "a folder".into()
  } else {
    "a file".into()
  };

  let relative = link
    .target
    .strip_prefix(home)
    .unwrap_or_else(|_| link.target.strip_prefix("/").unwrap_or(&link.target));
  TargetState::Replace {
    found,
    backup: backup_dir.join(relative).display().to_string(),
  }
}

// The default config is kept even when it isn't there yet: the plan is
// made before installing, and the package that ships it may be in the same
// apply. `make` checks again, after the installs.
fn start_state(link: &Wanted) -> TargetState {
  TargetState::Start {
    defaults: link.defaults.as_ref().map(|d| d.display().to_string()),
  }
}

/// The default config of a `Start` step, if it exists now.
pub fn defaults_now(state: &TargetState) -> Option<&str> {
  match state {
    TargetState::Start {
      defaults: Some(defaults),
    } if Path::new(defaults).exists() => Some(defaults),
    _ => None,
  }
}

fn points_to(link: &Path, source: &Path) -> bool {
  fs::read_link(link).is_ok_and(|to| to == source)
}

/// Makes one link: creates the parent folders, moves anything in the way
/// to its backup, then creates the symlink.
pub fn make(step: &LinkStep) -> Result<(), String> {
  make_link(step).map_err(|problem| {
    if !problem.contains("Permission denied") {
      return problem;
    }
    let owner_hint = [&step.link.target, &step.link.source]
      .into_iter()
      .find_map(|path| not_yours(path, &std::env::var_os("HOME").map(PathBuf::from)?));
    match owner_hint {
      Some(folder) => format!(
        "{problem}\n  {} belongs to another user (usually root, after a command ran with sudo). \
         Give it back to yourself with: sudo chown -R \"$USER:\" {}",
        folder.display(),
        folder.display()
      ),
      None => problem,
    }
  })
}

/// The nearest existing folder above `path` (or `path` itself) when it is
/// owned by someone other than the owner of your home folder.
fn not_yours(path: &Path, home: &Path) -> Option<PathBuf> {
  use std::os::unix::fs::MetadataExt;
  let you = fs::metadata(home).ok()?.uid();
  let mut current = Some(path);
  while let Some(dir) = current {
    if let Ok(meta) = fs::symlink_metadata(dir)
      && (meta.is_dir() || dir != path)
    {
      // The highest folder that isn't yours, so one chown fixes everything.
      let mut found = (meta.uid() != you).then(|| dir.to_path_buf());
      let mut up = dir.parent();
      while let Some(parent) = up {
        if !parent.starts_with(home) {
          break;
        }
        match fs::metadata(parent) {
          Ok(m) if m.uid() != you => found = Some(parent.to_path_buf()),
          _ => break,
        }
        up = parent.parent();
      }
      return found;
    }
    current = dir.parent();
  }
  None
}

fn make_link(step: &LinkStep) -> Result<(), String> {
  let target = &step.link.target;
  if let Some(parent) = target.parent() {
    fs::create_dir_all(parent).map_err(|e| format!("can't create {}: {e}", parent.display()))?;
  }

  if let TargetState::Replace { backup, .. } = &step.state {
    let backup = Path::new(backup);
    if let Some(parent) = backup.parent() {
      fs::create_dir_all(parent).map_err(|e| format!("can't create {}: {e}", parent.display()))?;
    }
    fs::rename(target, backup).map_err(|e| {
      format!(
        "can't move {} to {}: {e}",
        target.display(),
        backup.display()
      )
    })?;
  }

  let source = &step.link.source;
  match &step.state {
    TargetState::Adopt { .. } => {
      // An empty config/<id>/ may already be there: replace it.
      if source.is_dir() && is_empty_dir(source) {
        let _ = fs::remove_dir(source);
      }
      if let Some(parent) = source.parent() {
        fs::create_dir_all(parent)
          .map_err(|e| format!("can't create {}: {e}", parent.display()))?;
      }
      fs::rename(target, source).map_err(|e| {
        format!(
          "can't move {} into the profile ({}): {e}",
          target.display(),
          source.display()
        )
      })?;
    }
    TargetState::Start { .. } => {
      fs::create_dir_all(source).map_err(|e| format!("can't create {}: {e}", source.display()))?;
      if let Some(defaults) = defaults_now(&step.state) {
        copy_into(Path::new(defaults), source)?;
      }
    }
    _ => {}
  }

  if points_to(target, source) {
    return Ok(()); // the link is already there
  }
  // Installing a package earlier in this run can create an empty config
  // folder (for example an AUR build making ~/.config/spicetify/Themes).
  // There's nothing in it to keep, so it makes room for the link.
  if !target.is_symlink() && target.is_dir() && holds_no_files(target) {
    fs::remove_dir_all(target)
      .map_err(|e| format!("can't remove the empty folder {}: {e}", target.display()))?;
  }
  std::os::unix::fs::symlink(source, target)
    .map_err(|e| format!("can't create the link {}: {e}", target.display()))
}

/// True when a folder holds only (empty) folders: no files or links at all.
fn holds_no_files(dir: &Path) -> bool {
  walkdir::WalkDir::new(dir)
    .min_depth(1)
    .into_iter()
    .all(|entry| entry.map(|e| e.file_type().is_dir()).unwrap_or(false))
}

/// Copies a file into `dir`, or a folder's contents into `dir`.
fn copy_into(from: &Path, dir: &Path) -> Result<(), String> {
  let fail =
    |e: std::io::Error| format!("can't copy the default config from {}: {e}", from.display());
  if from.is_file() {
    let name = from.file_name().unwrap_or_default();
    fs::copy(from, dir.join(name)).map_err(fail)?;
    return Ok(());
  }
  for entry in walkdir::WalkDir::new(from).min_depth(1) {
    let entry = entry.map_err(|e| format!("can't read {}: {e}", from.display()))?;
    let relative = entry.path().strip_prefix(from).unwrap_or(entry.path());
    let to = dir.join(relative);
    if entry.file_type().is_dir() {
      fs::create_dir_all(&to).map_err(fail)?;
    } else {
      fs::copy(entry.path(), &to).map_err(fail)?;
    }
  }
  Ok(())
}

/// Removes a link DotForge made. If the profile still has the files, a
/// copy is put back in their place, so an app that stays installed keeps
/// its config. The originals stay in the profile folder.
pub fn unmake(step: &UnlinkStep) -> Result<(), String> {
  if !points_to(&step.target, &step.source) {
    return Ok(());
  }
  fs::remove_file(&step.target)
    .map_err(|e| format!("can't remove {}: {e}", step.target.display()))?;

  if step.source.is_dir() {
    fs::create_dir_all(&step.target)
      .map_err(|e| format!("can't create {}: {e}", step.target.display()))?;
    copy_into(&step.source, &step.target)?;
  } else if step.source.is_file() {
    fs::copy(&step.source, &step.target)
      .map_err(|e| format!("can't copy {} back: {e}", step.source.display()))?;
  }
  Ok(())
}

impl UnlinkStep {
  /// Does the profile still have the files (so a copy is put back)?
  pub fn keeps_a_copy(&self) -> bool {
    self.source.exists()
  }
}

/// Shows `/home/you/.config/hypr` as `~/.config/hypr`.
pub fn tilde(path: &Path, home: &Path) -> String {
  match path.strip_prefix(home) {
    Ok(rest) => format!("~/{}", rest.display()),
    Err(_) => path.display().to_string(),
  }
}

fn expand_home(directory: &str, home: &Path) -> PathBuf {
  match directory.strip_prefix("~/") {
    Some(rest) => home.join(rest),
    None => PathBuf::from(directory),
  }
}

/// Folder contents as (name, path), sorted; empty if it doesn't exist.
fn children(dir: &Path) -> Vec<(String, PathBuf)> {
  let mut items: Vec<(String, PathBuf)> = fs::read_dir(dir)
    .into_iter()
    .flatten()
    .flatten()
    .map(|e| (e.file_name().to_string_lossy().to_string(), e.path()))
    .collect();
  items.sort();
  items
}

fn is_empty_dir(dir: &Path) -> bool {
  fs::read_dir(dir).is_ok_and(|mut entries| entries.next().is_none())
}

/// Every file (and symlink) below `dir`, sorted.
fn files_under(dir: &Path) -> Vec<PathBuf> {
  let mut files: Vec<PathBuf> = walkdir::WalkDir::new(dir)
    .follow_links(false)
    .into_iter()
    .flatten()
    .filter(|e| !e.file_type().is_dir())
    .map(|e| e.into_path())
    .collect();
  files.sort();
  files
}

/// Updates what DotForge remembers: every link that is now in place.
pub fn remember(state: &mut ProfileState, made: &BTreeMap<PathBuf, PathBuf>, removed: &[PathBuf]) {
  for (target, source) in made {
    state
      .links
      .insert(target.display().to_string(), source.display().to_string());
  }
  for target in removed {
    state.links.remove(&target.display().to_string());
  }
}

#[cfg(test)]
mod tests {
  use super::*;

  fn catalog() -> Catalog {
    Catalog::load_with_user_dir(Path::new("/nonexistent")).unwrap()
  }

  fn ids(list: &[&str]) -> BTreeSet<String> {
    list.iter().map(|s| s.to_string()).collect()
  }

  #[test]
  fn maps_config_home_and_assets() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path();
    for folder in [
      "config/hyprland",
      "config/home/.config/git",
      "assets/wallpapers",
      "assets/icons/Papirus",
    ] {
      fs::create_dir_all(p.join(folder)).unwrap();
      fs::write(p.join(folder).join("some.file"), "").unwrap();
    }
    fs::write(p.join("config/hyprland/hyprland.conf"), "").unwrap();
    fs::write(p.join("config/home/.zshrc"), "").unwrap();
    fs::write(p.join("config/home/.config/git/config"), "").unwrap();

    let home = Path::new("/home/me");
    let (links, issues) = collect(p, &ids(&["hyprland"]), &catalog(), home);
    assert!(issues.is_empty(), "{issues:?}");

    let pairs: Vec<(String, String)> = links
      .iter()
      .map(|l| (l.label.clone(), tilde(&l.target, home)))
      .collect();
    assert_eq!(
      pairs,
      [
        ("~/.config/git/config".into(), "~/.config/git/config".into()),
        (
          "~/.config/git/some.file".into(),
          "~/.config/git/some.file".into()
        ),
        ("~/.zshrc".into(), "~/.zshrc".into()),
        ("hyprland".into(), "~/.config/hypr".into()),
        (
          "icons/Papirus".into(),
          "~/.local/share/icons/Papirus".into()
        ),
        (
          "wallpapers".into(),
          "~/.local/share/dotforge/wallpapers".into()
        ),
      ]
    );
  }

  #[test]
  fn a_folder_with_only_empty_folders_holds_no_files() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("spicetify");
    fs::create_dir_all(root.join("Themes")).unwrap();
    fs::create_dir_all(root.join("Extensions")).unwrap();
    assert!(holds_no_files(&root));
    fs::write(root.join("Themes/user.css"), "x").unwrap();
    assert!(!holds_no_files(&root));
  }

  #[test]
  fn empty_folders_are_not_linked() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path();
    for folder in [
      "config/kitty",
      "config/home",
      "assets/fonts",
      "assets/icons/Empty",
    ] {
      fs::create_dir_all(p.join(folder)).unwrap();
    }
    let (links, issues) = collect(p, &ids(&["kitty"]), &catalog(), Path::new("/home/me"));
    assert!(links.is_empty(), "{links:?}");
    assert!(issues.is_empty(), "{issues:?}");
  }

  #[test]
  fn reports_unknown_unused_and_conflicting_configs() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path();
    for folder in [
      "config/hyprlnd",
      "config/kitty",
      "config/git",
      "config/hyprland",
      "config/home/.config/hypr",
    ] {
      fs::create_dir_all(p.join(folder)).unwrap();
      fs::write(p.join(folder).join("some.file"), "").unwrap();
    }
    fs::write(p.join("config/home/.config/hypr/extra.conf"), "").unwrap();

    let (_, issues) = collect(
      p,
      &ids(&["hyprland", "git"]),
      &catalog(),
      Path::new("/home/me"),
    );
    let text: Vec<String> = issues
      .iter()
      .map(|i| format!("{}: {}", i.location, i.message))
      .collect();
    let has = |needle: &str| text.iter().any(|t| t.contains(needle));

    assert!(
      has("config/hyprlnd: there is no catalog entry 'hyprlnd'; did you mean 'hyprland'?"),
      "{text:?}"
    );
    assert!(
      has("config/kitty: 'kitty' is not in the profile"),
      "{text:?}"
    );
    assert!(
      has("config/git: the catalog doesn't know where 'git' keeps its config"),
      "{text:?}"
    );
    assert!(has("both want"), "{text:?}");
  }

  #[test]
  fn plans_create_linked_and_replace() {
    let dir = tempfile::tempdir().unwrap();
    let home = dir.path().join("home");
    let profile = dir.path().join("profile");
    fs::create_dir_all(&home).unwrap();
    fs::create_dir_all(profile.join("a")).unwrap();

    let wanted = |name: &str| Wanted {
      kind: "home",
      label: name.into(),
      source: profile.join("a"),
      target: home.join(name),
      defaults: None,
    };
    // already linked
    std::os::unix::fs::symlink(profile.join("a"), home.join("linked")).unwrap();
    // something in the way
    fs::write(home.join("taken"), "mine").unwrap();

    let backups = dir.path().join("backups");
    let (steps, _) = plan(
      vec![wanted("new"), wanted("linked"), wanted("taken")],
      &home,
      &backups,
      None,
    );
    assert_eq!(steps[0].state, TargetState::Create);
    assert_eq!(steps[1].state, TargetState::Linked);
    assert_eq!(
      steps[2].state,
      TargetState::Replace {
        found: "a file".into(),
        backup: backups.join("taken").display().to_string()
      }
    );

    for step in &steps {
      if step.needs_change() {
        make(step).unwrap();
      }
    }
    assert!(points_to(&home.join("new"), &profile.join("a")));
    assert!(points_to(&home.join("taken"), &profile.join("a")));
    assert_eq!(fs::read_to_string(backups.join("taken")).unwrap(), "mine");
  }

  #[test]
  fn unlinks_only_its_own_links() {
    let dir = tempfile::tempdir().unwrap();
    let source = dir.path().join("src");
    fs::create_dir_all(&source).unwrap();
    let ours = dir.path().join("ours");
    let replaced = dir.path().join("replaced");
    std::os::unix::fs::symlink(&source, &ours).unwrap();
    fs::write(&replaced, "user put a real file back").unwrap();

    let mut previous = ProfileState::default();
    for target in [&ours, &replaced] {
      previous
        .links
        .insert(target.display().to_string(), source.display().to_string());
    }

    let (_, unlinks) = plan(vec![], dir.path(), dir.path(), Some(&previous));
    assert_eq!(unlinks.len(), 1);
    assert_eq!(unlinks[0].target, ours);
    unmake(&unlinks[0]).unwrap();
    // The link is gone, and a copy of the profile's files took its place.
    assert!(fs::read_link(&ours).is_err());
    assert!(ours.is_dir());
    assert!(replaced.exists());
  }

  #[test]
  fn a_folder_owned_by_root_is_named_in_the_hint() {
    use std::os::unix::fs::MetadataExt;
    let dir = tempfile::tempdir().unwrap();
    let home = dir.path().join("home");
    fs::create_dir_all(home.join(".config/dotforge")).unwrap();
    if fs::metadata(&home).unwrap().uid() != 0 {
      return; // needs root to make folders owned by someone else
    }
    // Home belongs to "you" (uid 1000); .config and below stay root's.
    std::os::unix::fs::chown(&home, Some(1000), Some(1000)).unwrap();
    assert_eq!(
      not_yours(&home.join(".config/cava"), &home),
      Some(home.join(".config"))
    );
    assert_eq!(
      not_yours(&home.join(".config/dotforge/profiles/x"), &home),
      Some(home.join(".config"))
    );
    std::os::unix::fs::chown(home.join(".config"), Some(1000), Some(1000)).unwrap();
    std::os::unix::fs::chown(home.join(".config/dotforge"), Some(1000), Some(1000)).unwrap();
    assert_eq!(not_yours(&home.join(".config/cava"), &home), None);
  }
}
