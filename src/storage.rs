//! VISE stops a script's storage at 64 KiB unless its vise.ini allows more, and a long campaign needs more.
//! VISE has read the file by the time this runs, so a change counts from the next start on.

use std::fs;
use std::io::{ErrorKind, Write};
use std::path::{Path, PathBuf};

const KEY: &str = "max_storage_bytes";
const LINE: &str = "max_storage_bytes = 1048576";

#[derive(Debug, PartialEq)]
pub enum Room {
    /// The player's own value, or ours from an earlier start.
    Set,
    Added(PathBuf),
}

/// `own_data` is this mod's data folder; VISE's lies next to it.
pub fn make_room(own_data: &Path) -> std::io::Result<Room> {
    let vise = own_data.parent().ok_or(ErrorKind::NotFound)?.join("vise");
    // The two places VISE looks, in its order. It reads only the first that exists.
    let first = vise.join("vise.ini");
    let mut found = None;
    for path in [first.clone(), vise.join("scripts/vise.ini")] {
        match fs::read_to_string(&path) {
            Ok(text) => {
                found = Some((path, text));
                break;
            }
            Err(e) if e.kind() == ErrorKind::NotFound => {}
            Err(e) => return Err(e),
        }
    }
    let (path, text) = found.unwrap_or((first, String::new()));
    let Some(new) = with_room(&text) else { return Ok(Room::Set) };
    fs::create_dir_all(&vise)?;
    // Through a link to the file itself, and never a half-written one.
    let path = fs::canonicalize(&path).unwrap_or(path);
    let temp = path.with_extension("ini.perpetuity");
    let written = (|| {
        let mut file = fs::File::create(&temp)?;
        file.write_all(new.as_bytes())?;
        file.sync_all()?;
        if let Ok(old) = fs::metadata(&path) {
            fs::set_permissions(&temp, old.permissions())?;
        }
        fs::rename(&temp, &path)
    })();
    if written.is_err() {
        let _ = fs::remove_file(&temp);
    }
    written.map(|()| Room::Added(path))
}

/// The text with the line added, everything else as it was; `None` if it already has a value.
fn with_room(text: &str) -> Option<String> {
    let end = if text.contains("\r\n") { "\r\n" } else { "\n" };
    let mut active = true;
    let mut at = 0;
    let mut luau = None;
    for raw in text.split_inclusive('\n') {
        at += raw.len();
        let line = raw.trim_start_matches('\u{feff}').split([';', '#']).next().unwrap_or("").trim();
        if let Some(rest) = line.strip_prefix('[') {
            let name = rest.strip_suffix(']').unwrap_or("").trim().to_ascii_lowercase();
            active = name == "luau" || name == "vise";
            if name == "luau" && luau.is_none() {
                luau = Some(at);
            }
        } else if active && line.split_once('=').is_some_and(|(key, _)| key.trim().eq_ignore_ascii_case(KEY)) {
            return None;
        }
    }
    let (before, after) = text.split_at(luau.unwrap_or(text.len()));
    let gap = if before.is_empty() || before.ends_with('\n') { "" } else { end };
    let head = if luau.is_some() { String::new() } else { format!("[luau]{end}") };
    Some(format!("{before}{gap}{head}{LINE}{end}{after}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_line_goes_where_vise_reads_it() {
        assert_eq!(with_room("").unwrap(), "[luau]\nmax_storage_bytes = 1048576\n");
        assert_eq!(with_room("[vise]\na = 1").unwrap(), "[vise]\na = 1\n[luau]\nmax_storage_bytes = 1048576\n");
        assert_eq!(with_room("[Luau]\r\nb = 2\r\n[x]\r\n").unwrap(), "[Luau]\r\nmax_storage_bytes = 1048576\r\nb = 2\r\n[x]\r\n");
        assert_eq!(with_room("[luau]").unwrap(), "[luau]\nmax_storage_bytes = 1048576\n");
        // Commented out, or in a section VISE does not read it from.
        assert!(with_room("; max_storage_bytes = 5\n").is_some());
        assert!(with_room("[tracer]\nmax_storage_bytes = 5\n").is_some());
    }

    #[test]
    fn a_value_that_is_there_stays() {
        for text in ["max_storage_bytes=5", "\u{feff}[luau]\nMAX_STORAGE_BYTES = 70000 ; mine\n", "[vise]\n max_storage_bytes = 1\n"] {
            assert_eq!(with_room(text), None);
        }
    }

    #[test]
    fn files() {
        let root = std::env::temp_dir().join(format!("perpetuity-room-{}", std::process::id()));
        let own = root.join("perpetuity");
        let ini = root.join("vise/vise.ini");
        assert_eq!(make_room(&own).unwrap(), Room::Added(ini.clone()));
        let once = fs::read_to_string(&ini).unwrap();
        assert_eq!(make_room(&own).unwrap(), Room::Set);
        assert_eq!(fs::read_to_string(&ini).unwrap(), once);
        // Only the second place has a file: a new one in the first would hide it.
        fs::remove_file(&ini).unwrap();
        fs::create_dir_all(root.join("vise/scripts")).unwrap();
        let second = root.join("vise/scripts/vise.ini");
        fs::write(&second, "[vise]\nkeep = 1\n").unwrap();
        assert!(matches!(make_room(&own).unwrap(), Room::Added(_)));
        assert!(!ini.exists() && fs::read_to_string(&second).unwrap().starts_with("[vise]\nkeep = 1\n"));
        // Not text: left alone.
        fs::write(&ini, [0xff, 0xfe, 0x00]).unwrap();
        assert!(make_room(&own).is_err());
        assert_eq!(fs::read(&ini).unwrap(), [0xff, 0xfe, 0x00]);
        fs::remove_dir_all(&root).unwrap();
    }
}
