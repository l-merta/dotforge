//! Installed-package databases of the non-Arch families: dpkg (Debian,
//! Ubuntu, Mint) and rpm (Fedora, openSUSE).

use std::fs;
use std::path::Path;
use std::process::Command;

use super::pacman::InstalledPackages;

/// Reads `<root>/var/lib/dpkg/status`. Returns `None` without a dpkg database.
pub fn dpkg_installed(root: &Path) -> Option<InstalledPackages> {
  let text = fs::read_to_string(root.join("var/lib/dpkg/status")).ok()?;
  Some(parse_dpkg_status(&text))
}

/// Parses dpkg's status file: blank-line separated blocks with `Package:`,
/// `Status:` and `Provides:` lines. Only fully installed packages count.
pub fn parse_dpkg_status(text: &str) -> InstalledPackages {
  let mut packages = InstalledPackages::default();
  for block in text.split("\n\n") {
    let mut name = None;
    let mut installed = false;
    let mut provides = Vec::new();
    for line in block.lines() {
      if let Some(value) = line.strip_prefix("Package:") {
        name = Some(value.trim().to_string());
      } else if let Some(value) = line.strip_prefix("Status:") {
        installed = value.trim().ends_with(" installed");
      } else if let Some(value) = line.strip_prefix("Provides:") {
        provides.extend(
          value
            .split(',')
            .filter_map(|item| item.split_whitespace().next().map(str::to_string)),
        );
      }
    }
    if let (Some(name), true) = (name, installed) {
      packages.names.insert(name);
      packages.provides.extend(provides);
    }
  }
  packages
}

/// Asks `rpm` which packages are installed (the rpm database is a binary
/// file, so it can't be read directly). Returns `None` without rpm.
pub fn rpm_installed(root: &Path) -> Option<InstalledPackages> {
  let output = Command::new("rpm")
    .arg("--root")
    .arg(root)
    .args(["-qa", "--qf", "%{NAME}\t[%{PROVIDENAME} ]\n"])
    .output()
    .ok()?;
  if !output.status.success() {
    return None;
  }
  Some(parse_rpm_list(&String::from_utf8_lossy(&output.stdout)))
}

/// Parses `name<TAB>provide provide ...` lines.
pub fn parse_rpm_list(text: &str) -> InstalledPackages {
  let mut packages = InstalledPackages::default();
  for line in text.lines() {
    let (name, provides) = line.split_once('\t').unwrap_or((line, ""));
    let name = name.trim();
    if name.is_empty() {
      continue;
    }
    packages.names.insert(name.to_string());
    packages.provides.extend(
      provides
        .split_whitespace()
        // Skip things like `libc.so.6()(64bit)` and `config(foo)`.
        .filter(|p| !p.contains('('))
        .map(str::to_string),
    );
  }
  packages
}

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn reads_dpkg_status() {
    let text = "Package: kitty\nStatus: install ok installed\nVersion: 0.32\n\n\
                Package: old\nStatus: deinstall ok config-files\n\n\
                Package: i3-wm\nStatus: install ok installed\nProvides: x-window-manager, i3 (= 4.23)\n";
    let packages = parse_dpkg_status(text);
    assert!(packages.has("kitty"));
    assert!(packages.has("i3-wm"));
    assert!(packages.has("x-window-manager"));
    assert!(packages.has("i3"));
    assert!(!packages.has("old"));
    assert_eq!(packages.count(), 2);
  }

  #[test]
  fn reads_rpm_list() {
    let text = "kitty\tkitty kitty(x86-64) libc.so.6()(64bit) \nsway\tsway \n";
    let packages = parse_rpm_list(text);
    assert!(packages.has("kitty"));
    assert!(packages.has("sway"));
    assert!(!packages.has("libc.so.6()(64bit)"));
    assert_eq!(packages.count(), 2);
  }
}
