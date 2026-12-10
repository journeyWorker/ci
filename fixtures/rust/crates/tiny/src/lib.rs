/// Adds two numbers.
///
/// ```
/// assert_eq!(tiny::add(1, 2), 3);
/// ```
pub fn add(a: u32, b: u32) -> u32 {
    a + b
}

#[cfg(test)]
mod tests {
    use super::add;

    #[test]
    fn adds() {
        assert_eq!(add(2, 2), 4);
    }

    // The self-test calls rust.yml with `mise: true`; fails if mise.toml's tools are not on PATH.
    #[test]
    fn mise_tool_on_path() {
        let status = std::process::Command::new("just").arg("--version").status();
        assert!(
            status.is_ok_and(|s| s.success()),
            "`just` from mise.toml is not on PATH"
        );
    }
}
