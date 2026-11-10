//! Reading and writing files.

use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::Path;

use crate::error::{Error, Result};

pub fn read(path: &Path) -> Result<Vec<u8>> {
    fs::read(path).map_err(|e| Error::new(format!("cannot read '{}': {e}", path.display())))
}

/// Write `bytes` to `path`, overwriting it in place so that links,
/// ownership, permissions and extended attributes are kept. A new file is
/// created with mode 0777 less the umask. If `path` is a running executable
/// (`ETXTBSY`), a new file with its permissions is renamed over it instead.
pub fn write(path: &Path, bytes: &[u8]) -> Result<()> {
    crate::debug!("writing {}", path.display());
    let fail = |e: std::io::Error| Error::new(format!("cannot write '{}': {e}", path.display()));
    let mut options = OpenOptions::new();
    options.write(true).create(true).truncate(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        options.mode(0o777);
    }
    match options.open(path) {
        Ok(mut f) => f.write_all(bytes).map_err(fail),
        Err(e) if cfg!(target_os = "linux") && e.raw_os_error() == Some(26) => replace(path, bytes).map_err(fail),
        Err(e) => Err(fail(e)),
    }
}

fn replace(path: &Path, bytes: &[u8]) -> std::io::Result<()> {
    let target = fs::canonicalize(path)?;
    let permissions = fs::metadata(&target)?.permissions();
    let name = target.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let tmp = target.with_file_name(format!(".{name}.patchelf-{}", std::process::id()));
    let result = (|| {
        let mut f = OpenOptions::new().write(true).create_new(true).open(&tmp)?;
        f.write_all(bytes)?;
        f.sync_all()?;
        fs::set_permissions(&tmp, permissions)?;
        fs::rename(&tmp, &target)
    })();
    if result.is_err() {
        let _ = fs::remove_file(&tmp);
    }
    result
}
