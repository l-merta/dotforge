// The built-in catalog is compiled into the program (include_dir!). Cargo
// doesn't notice new files in a folder by itself, so tell it to rebuild
// whenever anything in catalog/ changes.
fn main() {
  println!("cargo:rerun-if-changed=catalog");
}
