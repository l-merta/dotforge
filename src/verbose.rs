//! `--verbose`: extra details on stderr, for troubleshooting.
//!
//! Turned on once in `main`. Anywhere in the program, `verbose::note(...)`
//! prints a line starting with `[verbose]` when it is on, and does nothing
//! otherwise. It never changes stdout, so `--json` output stays clean.

use std::sync::atomic::{AtomicBool, Ordering};

static ON: AtomicBool = AtomicBool::new(false);

pub fn enable() {
  ON.store(true, Ordering::Relaxed);
}

pub fn note(message: impl AsRef<str>) {
  if ON.load(Ordering::Relaxed) {
    eprintln!("[verbose] {}", message.as_ref());
  }
}
