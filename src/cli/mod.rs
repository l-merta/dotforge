use clap::{Parser, Subcommand};

pub mod apply;
pub mod catalog;
pub mod config;
pub mod profile;
pub mod system;

#[derive(Parser, Debug)]
#[command(name = "dotforge")]
#[command(version)]
#[command(about = "DotForge - A Linux desktop setup and rice manager")]
#[command(long_about = "DotForge - A Linux desktop setup and rice manager\n\n\
Describe the computer you want in a profile (desktop, compositor, apps, configs),\n\
and DotForge installs what is missing and links your configs, after showing you the plan.")]
#[command(after_help = "Get started:\n  \
dotforge profile create desktop    make a profile\n  \
dotforge profile edit desktop      fill it in\n  \
dotforge profile apply desktop     install it (shows the plan and asks first)\n\n\
Docs: https://github.com/l-merta/dotforge#documentation")]
pub struct Cli {
  /// Print the result as JSON instead of text (works with every command)
  #[arg(long, global = true)]
  pub json: bool,

  /// Print extra details on stderr (files used, what was detected), for troubleshooting
  #[arg(long, short = 'v', global = true)]
  pub verbose: bool,

  #[command(subcommand)]
  pub command: Commands,
}

#[derive(Subcommand, Debug)]
pub enum Commands {
  /// Browse and check the DotForge catalog
  Catalog {
    #[command(subcommand)]
    command: catalog::CatalogCommands,
  },

  /// Manage DotForge profiles
  Profile {
    #[command(subcommand)]
    command: profile::ProfileCommands,
  },

  /// See what DotForge detects about this machine
  System {
    #[command(subcommand)]
    command: system::SystemCommands,
  },

  /// Show or change DotForge's own settings
  Config {
    #[command(subcommand)]
    command: config::ConfigCommands,
  },
}
