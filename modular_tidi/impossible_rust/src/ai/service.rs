use std::collections::HashSet;
use std::sync::{Mutex, MutexGuard};

use super::grid::{Annotation, GridMirror};
use super::nav::{find_path_avoiding, key, PathProfile};
use crate::byond::{self, Args, Value};

static MIRROR: Mutex<Option<GridMirror>> = Mutex::new(None);

fn mirror() -> MutexGuard<'static, Option<GridMirror>> {
    MIRROR.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub(super) fn with_mirror<T>(body: impl FnOnce(&mut GridMirror) -> Result<T, String>) -> Result<T, String> {
    let mut guard = mirror();
    let grid = guard.as_mut().ok_or_else(|| "state:nav grid not initialised".to_string())?;
    body(grid)
}

fn ok() -> Result<Value, String> {
    byond::string("ok")
}

macro_rules! export {
    ($name:ident, |$args:ident| $body:block) => {
        #[no_mangle]
        pub unsafe extern "C" fn $name(n: u32, v: *const Value) -> Value {
            let $args = unsafe { Args::new(n, v) };
            byond::export(move || $body)
        }
    };
}

pub(super) use export;

pub fn init(width: i32, height: i32, levels: i32, links: &[f32]) -> Result<(), String> {
    let mut grid = GridMirror::default();
    if !grid.init(width, height, levels) {
        return Err(format!("args:bad grid size {width}x{height}x{levels}"));
    }
    for link in links.as_chunks::<3>().0 {
        if !grid.set_z_link(link[0] as i32, link[1] as i32, link[2] as i32) {
            return Err(format!("args:bad z link {} {} {}", link[0], link[1], link[2]));
        }
    }
    *mirror() = Some(grid);
    Ok(())
}

pub fn update_cells(flat: &[f32]) -> Result<usize, String> {
    with_mirror(|grid| {
        Ok(flat
            .as_chunks::<4>()
            .0
            .iter()
            .filter(|c| grid.set_cell(c[0] as i32, c[1] as i32, c[2] as i32, c[3] as u8))
            .count())
    })
}

pub fn update_edges(flat: &[f32]) -> Result<usize, String> {
    with_mirror(|grid| {
        Ok(flat
            .as_chunks::<4>()
            .0
            .iter()
            .filter(|c| grid.set_edge(c[0] as i32, c[1] as i32, c[2] as i32, c[3] as u8))
            .count())
    })
}

pub fn update_door_integrity(flat: &[f32]) -> Result<usize, String> {
    with_mirror(|grid| {
        Ok(flat
            .as_chunks::<4>()
            .0
            .iter()
            .filter(|c| {
                grid.set_annotation(c[0] as i32, c[1] as i32, c[2] as i32, Annotation::DoorIntegrity, c[3].clamp(0.0, 65535.0) as u16)
            })
            .count())
    })
}

#[allow(clippy::too_many_arguments)]
pub fn find(start: (i32, i32, i32), goal: (i32, i32, i32), max_cost: f32, profile: u32, avoid: &[f32]) -> Result<Vec<f32>, String> {
    let blocked: HashSet<u32> = avoid
        .as_chunks::<3>()
        .0
        .iter()
        .map(|p| key(p[0] as i32, p[1] as i32, p[2] as i32))
        .collect();
    with_mirror(|grid| {
        Ok(find_path_avoiding(
            grid,
            start.0,
            start.1,
            start.2,
            goal.0,
            goal.1,
            goal.2,
            max_cost,
            &PathProfile::unpack(profile),
            &blocked,
        ))
    })
}

fn coords(args: &Args, first: usize) -> Result<(i32, i32, i32), String> {
    Ok((args.num(first)? as i32, args.num(first + 1)? as i32, args.num(first + 2)? as i32))
}

export!(nav_init, |args| {
    let (width, height, levels) = coords(&args, 0)?;
    init(width, height, levels, &args.nums(3)?)?;
    ok()
});

export!(nav_load_rows, |args| {
    let z = args.num(0)? as i32;
    let y0 = args.num(1)? as i32;
    let y1 = args.num(2)? as i32;
    let cells = args.text(3)?;
    let edges = args.text(4)?;
    with_mirror(|grid| grid.load_rows(z, y0, y1, &cells, &edges).map_err(|e| format!("args:{e}")))?;
    ok()
});

export!(nav_audit_rows, |args| {
    let z = args.num(0)? as i32;
    let y0 = args.num(1)? as i32;
    let y1 = args.num(2)? as i32;
    let cells = args.text(3)?;
    let edges = args.text(4)?;
    let mismatches = with_mirror(|grid| grid.audit_rows(z, y0, y1, &cells, &edges, None).map_err(|e| format!("args:{e}")))?;
    byond::num(mismatches as f32)
});

export!(nav_update_cells, |args| {
    let applied = update_cells(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_update_edges, |args| {
    let applied = update_edges(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_update_doors, |args| {
    let applied = update_door_integrity(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_find_path, |args| {
    let start = coords(&args, 0)?;
    let goal = coords(&args, 3)?;
    let max_cost = args.num(6)?;
    let profile = args.num(7)? as u32;
    let avoid = if args.len() > 8 { args.nums(8)? } else { Vec::new() };
    byond::list_of_nums(&find(start, goal, max_cost, profile, &avoid)?)
});

export!(nav_cell, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let code = with_mirror(|grid| Ok(grid.cell_at(x, y, z)))?;
    byond::num(code as f32)
});
