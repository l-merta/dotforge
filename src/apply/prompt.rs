//! Asking the user questions. Questions go to stderr, answers come from
//! stdin. If there is no answer (stdin closed), the safe choice is used.

use std::io::{BufRead, Write};

use serde::Serialize;

/// What to do with an entry that was removed from the profile.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum DroppedChoice {
  /// Uninstall its packages.
  Remove,
  /// Leave it installed and stop managing it.
  Ignore,
  /// Do nothing now and ask again next time (the safe default).
  Keep,
}

pub trait Prompter {
  /// A yes/no question. Default: no.
  fn confirm(&mut self, question: &str) -> bool;
  /// The remove / ignore / keep question about a dropped entry.
  fn dropped(&mut self, question: &str) -> DroppedChoice;
}

pub struct StdinPrompter;

/// How often a question is asked again after an answer it doesn't understand.
const MAX_TRIES: usize = 3;

fn parse_dropped(answer: &str) -> Option<DroppedChoice> {
  match answer {
    "r" | "remove" => Some(DroppedChoice::Remove),
    "i" | "ignore" => Some(DroppedChoice::Ignore),
    "" | "k" | "keep" => Some(DroppedChoice::Keep),
    _ => None,
  }
}

impl StdinPrompter {
  fn ask(&mut self, question: &str) -> String {
    eprint!("{question} ");
    let _ = std::io::stderr().flush();

    let mut answer = String::new();
    match std::io::stdin().lock().read_line(&mut answer) {
      Ok(0) | Err(_) => {
        eprintln!("(no answer)");
        String::new()
      }
      Ok(_) => answer.trim().to_lowercase(),
    }
  }
}

impl Prompter for StdinPrompter {
  fn confirm(&mut self, question: &str) -> bool {
    matches!(self.ask(&format!("{question} [y/N]")).as_str(), "y" | "yes")
  }

  fn dropped(&mut self, question: &str) -> DroppedChoice {
    let question = format!("{question} [r]emove / [i]gnore / [k]eep for now (default)");
    // A few tries, then the safe choice: a script piping answers in (for
    // example `yes y | dotforge profile apply`) must not loop forever.
    for _ in 0..MAX_TRIES {
      match parse_dropped(&self.ask(&question)) {
        Some(choice) => return choice,
        None => eprintln!("Please answer r, i or k."),
      }
    }
    eprintln!("No valid answer, keeping it for now.");
    DroppedChoice::Keep
  }
}

/// Answers every question with the safe choice: used with `--yes`, which
/// confirms the plan but never uninstalls anything.
pub struct YesPrompter;

impl Prompter for YesPrompter {
  fn confirm(&mut self, _question: &str) -> bool {
    true
  }

  fn dropped(&mut self, _question: &str) -> DroppedChoice {
    DroppedChoice::Keep
  }
}

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn dropped_answers() {
    assert_eq!(parse_dropped("r"), Some(DroppedChoice::Remove));
    assert_eq!(parse_dropped("ignore"), Some(DroppedChoice::Ignore));
    assert_eq!(parse_dropped(""), Some(DroppedChoice::Keep));
    assert_eq!(parse_dropped("y"), None);
  }
}
